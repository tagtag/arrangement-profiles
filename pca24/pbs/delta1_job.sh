#!/bin/bash
#=====================================================================
# Delta_block of setting 1 (leading space) with all 24 arrangements stored,
# autoregressive models (gpt2, gpt2-medium, gpt2-large, gpt2-xl,
# Qwen/Qwen3-4B-Base), seven corpora.  One worker job of the 96-core run.
#
# Tasks (model, corpus, shard) sit as files in a queue shared by all jobs:
#   $D1/queue/todo/big/    Qwen3-4B-Base tasks   (16 GB per process in float32)
#   $D1/queue/todo/small/  gpt2 ladder tasks     (<= 7 GB per process)
# A worker claims a task by renaming its file into queue/claimed/ (atomic, so
# no two workers get the same task), runs block_order_pll.py, checks the output
# and moves the task to queue/done/ (or queue/failed/).  Workers keep claiming
# until the queues they may take from are empty, so the jobs balance
# themselves whatever the real cost of each model turns out to be.
#
#   CLASS=big    2 workers x 6 threads; takes big tasks, then small ones
#   CLASS=small  4 workers x 3 threads; takes small tasks only
#
# Submitted by submit_delta1.sh, not by hand.  Variables (qsub -v):
#   CLASS, D1 (queue/results folder), REPO (sigma-order), HF_HOME,
#   PYENV (module|conda|venv), MODULE, CONDA_ENV, VENV
#
# Qlist is a node resource and must sit inside the select chunk (otherwise
# "Insufficient amount of resource: Qlist").  SMALL: at most 12 cores, 48 GB,
# 12 h per job, 96 cores per user.
#=====================================================================
#PBS -q SMALL
#PBS -l select=1:ncpus=12:mem=46gb:Qlist=SMALL
#PBS -l walltime=12:00:00
#PBS -N delta1
#PBS -j oe

set -u
: "${CLASS:?CLASS must be big or small}" "${D1:?}" "${REPO:?}"
: "${PYENV:=module}"; : "${MODULE:=pytorch/2.4.1}"; : "${CONDA_ENV:=base}"; : "${VENV:=$HOME/venv-aoar}"
: "${HF_HOME:=$HOME/.cache/huggingface}"
: "${BLKORD_PY:=block_order_pll.py}"      # replaced only by the local test

case "$CLASS" in
  big)   K=2; T=6; QUEUES="big small" ;;
  small) K=4; T=3; QUEUES="small" ;;
  *) echo "ERROR: CLASS=$CLASS"; exit 1 ;;
esac

if [ "$PYENV" != "none" ]; then
  source /etc/profile.d/modules.sh
  case "$PYENV" in
    conda)
      if [ -f "$HOME/miniconda3/etc/profile.d/conda.sh" ]; then . "$HOME/miniconda3/etc/profile.d/conda.sh"; fi
      conda activate "$CONDA_ENV" ;;
    module) module load "$MODULE" ;;
    venv)   module load Python/3.13.7; . "$VENV/bin/activate" ;;
    *) echo "ERROR: unknown PYENV=$PYENV"; exit 1 ;;
  esac
fi

export HF_HOME HF_HUB_OFFLINE=1 TRANSFORMERS_OFFLINE=1 TOKENIZERS_PARALLELISM=false
export SIGMA_PREFIX_SPACE=1            # setting 1: Ref. [1]'s leading space
OI="$REPO/order-intervention"
Q="$D1/queue"; RES="$D1/results"; LOGD="$D1/logs"
mkdir -p "$Q/claimed" "$Q/done" "$Q/failed" "$RES" "$LOGD"
cd "$OI" || exit 1
JOB="${PBS_JOBID:-local$$}"
echo "=== delta1 worker job $JOB  class $CLASS  ($K workers x $T threads)  host $(hostname)  $(date)"

# ---- preflight ---------------------------------------------------------
# 1. block_order_pll.py must store "perms" (RunPod version, or this folder's patch)
md5=$(md5sum "$BLKORD_PY" | cut -d' ' -f1)
case "$md5" in
  0f50f4e4710773808a14e64eb1635d3e) echo "  block_order_pll.py: RunPod 2A/2B version (stores perms)" ;;
  0db9277438580cd2dac79f11bffff9d2) echo "  block_order_pll.py: GitHub version + pca24/blkord_perms.patch (stores perms)" ;;
  *) if [ "$BLKORD_PY" = block_order_pll.py ]; then
       echo "ERROR: block_order_pll.py md5 $md5 is neither version that stores perms."
       echo "       Apply the patch:  cd $REPO && git apply pca24/blkord_perms.patch"
       exit 1
     fi ;;
esac
# 2. bookkeeping self-test (no weights)
if [ "$BLKORD_PY" = block_order_pll.py ]; then
  python3 -I block_order_selftest.py > "$LOGD/selftest_$JOB.log" 2>&1 \
    || { echo "ERROR: block_order_selftest.py failed (see $LOGD/selftest_$JOB.log)"; exit 1; }
  tail -1 "$LOGD/selftest_$JOB.log" | sed 's/^/  /'
  python3 -I -c "import torch, transformers; print('  torch', torch.__version__, ' transformers', transformers.__version__)"
fi
# 3. the models this job may run: in the cache and loadable by this transformers
need=$(cat "$Q"/todo/big/* "$Q"/todo/small/* "$Q"/claimed/* 2>/dev/null | cut -f1 | sort -u)
[ "$CLASS" = small ] && need=$(echo "$need" | grep -v '^Qwen/' || true)
if [ "$BLKORD_PY" = block_order_pll.py ] && [ -n "$need" ]; then
  python3 -I - $need <<'PY' || exit 1
import sys
from huggingface_hub import snapshot_download
from transformers import AutoConfig
from transformers.models.auto.modeling_auto import MODEL_FOR_CAUSAL_LM_MAPPING_NAMES as M
bad = []
for rid in sys.argv[1:]:
    try:
        snapshot_download(repo_id=rid, local_files_only=True)
        t = AutoConfig.from_pretrained(rid).model_type
        ok = t in M
        print(f"  {'ok     ' if ok else 'UNSUPP '} {rid}  (model_type {t})")
        if not ok: bad.append(rid)
    except Exception as e:
        print(f"  MISSING {rid}  ({type(e).__name__})"); bad.append(rid)
if bad:
    print("ERROR: not usable here: " + ", ".join(bad)); sys.exit(1)
PY
fi

# ---- queue -------------------------------------------------------------
claim() {      # print the name of a task this worker now owns
  local q t
  for q in $QUEUES; do
    for t in $(ls "$Q/todo/$q" 2>/dev/null | sort); do
      if mv "$Q/todo/$q/$t" "$Q/claimed/$t" 2>/dev/null; then echo "$t"; return 0; fi
    done
  done
  return 1
}
texts_of() {
  case "$1" in
    graphcorpus|graphcorpus_gpt) echo "$REPO/correction/data/inputs/fixed_text_$1.json" ;;
    *) echo "$OI/fixed_text_$1.json" ;;
  esac
}
run_task() {   # $1 task file name, $2 worker id
  local t="$1" w="$2" model corpus si sn tag out tmp log
  IFS=$'\t' read -r model corpus si sn < "$Q/claimed/$t"
  tag=$(echo "$model" | tr '/' '_')
  out="$RES/blkord_${tag}__${corpus}__${si}-${sn}.json"
  tmp="$out.tmp.$JOB.$w"; log="$LOGD/${t%.task}.log"
  if [ -s "$out" ]; then mv "$Q/claimed/$t" "$Q/done/$t"; return 0; fi
  echo "  [w$w $(date +%H:%M:%S)] start $model $corpus $si/$sn"
  local t0=$(date +%s) pid rc
  # One model load at a time per job: loading can briefly need about twice the
  # model's memory, and two loads at once could pass the job's memory limit.
  # The lock is released when block_order_pll.py prints its "# model=" line
  # (printed right after the model is loaded) or exits.
  while ! mkdir "$LOADLOCK" 2>/dev/null; do sleep 2; done
  OMP_NUM_THREADS=$T MKL_NUM_THREADS=$T python3 "$BLKORD_PY" \
        --model "$model" --kind causal --texts "$(texts_of "$corpus")" \
        --device cpu --dtype float32 --threads "$T" --max-perms 24 \
        --rearrange text --shard "$si/$sn" --out "$tmp" > "$log" 2>&1 &
  pid=$!
  while kill -0 "$pid" 2>/dev/null && ! grep -q '^# model=' "$log"; do sleep 2; done
  rmdir "$LOADLOCK"
  wait "$pid"; rc=$?
  if [ "$rc" -eq 0 ] && python3 -I - "$tmp" >> "$log" 2>&1 <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["prefix_space"] is True and d["rearrange"] == "text", "wrong setting"
assert d["records"], "no records"
for r in d["records"]:
    P = r["perms"]
    assert len(P) == 24, "not 24 arrangements"
    assert abs(P["0,1,2,3"] - r["sigma_written"]) < 1e-12, "perms vs sigma_written"
print(f"output check ok: {len(d['records'])} records with 24 values")
PY
  then
    mv "$tmp" "$out" && mv "$Q/claimed/$t" "$Q/done/$t"
    echo "  [w$w $(date +%H:%M:%S)] done  $model $corpus $si/$sn  ($(( $(date +%s) - t0 )) s)"
    return 0
  else
    rm -f "$tmp"; mv "$Q/claimed/$t" "$Q/failed/$t"
    echo "  [w$w $(date +%H:%M:%S)] FAILED $model $corpus $si/$sn  (log: $log)"
    return 1
  fi
}
worker() {
  local w="$1" t nf=0
  while t=$(claim); do run_task "$t" "$w" || nf=$((nf + 1)); done
  return $nf
}

LOADLOCK="${TMPDIR:-/tmp}/pca24_delta1_load.$JOB"
rmdir "$LOADLOCK" 2>/dev/null
pids=""
for w in $(seq 1 $K); do worker "$w" & pids="$pids $!"; done
nfail=0
for p in $pids; do wait "$p" || nfail=$((nfail + 1)); done
echo "=== job $JOB finished $(date): workers with failures: $nfail"
echo "    queue: todo $(ls "$Q"/todo/big "$Q"/todo/small 2>/dev/null | grep -c task)  claimed $(ls "$Q/claimed" | wc -l)  done $(ls "$Q/done" | wc -l)  failed $(ls "$Q/failed" | wc -l)"
[ "$nfail" -eq 0 ]
