#!/bin/bash
#=====================================================================
# RunPod runbook: setting 1 (Ref. [1]'s leading space, re-tokenized
# arrangements) for gpt2, gpt2-medium, gpt2-large, gpt2-xl and
# Qwen/Qwen3-4B-Base on the seven corpora, storing for all 24 arrangements
# both Delta_block ("perms", as the delta1 rerun of 2026-11-30) and the log P
# of the arrangement itself ("logp", the new part: the reversal-symmetric half
# of log P that Delta drops).  Same code, setting and precision (float32) as
# the delta1 rerun; block_order_pll.py = GitHub + pca24/blkord_perms.patch +
# pca24/arlogp/blkord_logp.patch (md5 1b99ab97919b36b84a4cf3ea3a1aecd5).
#
# Start it with start_arlogp.sh (nohup, log in run.log); watch with
# status_arlogp.sh.  Deliverable: arlogp_results.tgz in this folder.
#
#   GPUs     any number (one worker per GPU); tested plan: 4 x RTX 4090 or
#            4 x A100 SXM.  24 GB VRAM is enough (Qwen3-4B in float32 ~16 GB).
#   disk     >= 40 GB (weights ~20 GB: safetensors only)
#   time     about 1.4 GPU-hours of scoring (from the 2026-11-26/27 runs;
#            the delta1 rerun took ~25 min on 4 x A100) + 15-20 min of setup
#
# Variables: MIN_TFLOPS (40; 0 skips the GPU check), SKIP_HEALTH=1,
#            LIMIT (texts per category, for a trial; empty = all)
#=====================================================================
set -uo pipefail
WORK="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$WORK"
: "${MIN_TFLOPS:=40}"; : "${SKIP_HEALTH:=0}"; : "${LIMIT:=}"
export HF_HOME="$WORK/hf" TOKENIZERS_PARALLELISM=false SIGMA_PREFIX_SPACE=1
RES="$WORK/results_arlogp"; LOGD="$WORK/logs"; Q="$WORK/queue"
mkdir -p "$RES" "$LOGD" "$Q/todo" "$Q/claimed" "$Q/done" "$Q/failed"
MODELS="gpt2 gpt2-medium gpt2-large gpt2-xl Qwen/Qwen3-4B-Base"
CORPORA="graphcorpus graphcorpus_gpt Opus46 GPT54 GPT56 Gemini31 Fable5"
die() { echo "STOP: $*"; exit 1; }

echo "=== 0. machine  $(date)"
nvidia-smi --query-gpu=index,name,memory.total,driver_version --format=csv || die "no GPU visible"
NG=$(nvidia-smi --query-gpu=index --format=csv,noheader | wc -l)
df -h "$WORK" | tail -1
free -g | head -2

echo "=== 1. bundle intact (md5, checked from inside this folder)"
md5sum -c --quiet MD5SUMS.txt || die "bundle files differ from MD5SUMS.txt"
[ "$(md5sum block_order_pll.py | cut -d' ' -f1)" = 1b99ab97919b36b84a4cf3ea3a1aecd5 ] \
  || die "block_order_pll.py is not the version that stores perms and logp"
echo "  ok"

echo "=== 2. dependencies"
python3 -c "import torch; print('  torch', torch.__version__, 'cuda', torch.version.cuda)" \
  || pip install --quiet -U torch
# Qwen3 needs transformers >= 4.51; stay on the 4.x line as in the earlier runs
pip install --quiet -U "transformers>=4.51,<5" huggingface_hub scipy numpy || die "pip failed"
python3 - <<'PY' || exit 1
import torch, transformers, sys
from transformers.models.auto.modeling_auto import MODEL_FOR_CAUSAL_LM_MAPPING_NAMES as M
print(f"  python {sys.version.split()[0]}  torch {torch.__version__}  transformers {transformers.__version__}")
assert torch.cuda.is_available(), "no CUDA"
assert "qwen3" in M, "this transformers cannot load Qwen3"
for g in range(torch.cuda.device_count()):
    p = torch.cuda.get_device_properties(g); print(f"  gpu{g} {p.name} {p.total_memory/1024**3:.0f} GiB")
PY

if [ "$SKIP_HEALTH" != 1 ] && [ "$MIN_TFLOPS" != 0 ]; then
  echo "=== 2b. GPU health (bf16 8192x8192 matmul per GPU; stop below $MIN_TFLOPS TFLOPS)"
  nvidia-smi --query-gpu=index,temperature.gpu,power.draw,power.limit,clocks.sm,clocks.max.sm,clocks_throttle_reasons.active --format=csv
  python3 - "$MIN_TFLOPS" <<'PY' || exit 1
import sys, time, torch
lim = float(sys.argv[1]); bad = []
for g in range(torch.cuda.device_count()):
    d = f"cuda:{g}"; a = torch.randn(8192, 8192, dtype=torch.bfloat16, device=d); b = torch.randn_like(a)
    for _ in range(3): a @ b
    torch.cuda.synchronize(d); t = time.time()
    for _ in range(20): a @ b
    torch.cuda.synchronize(d); tf = 2 * 8192**3 * 20 / (time.time() - t) / 1e12
    print(f"  gpu{g}: {tf:6.1f} TFLOPS"); bad += [g] if tf < lim else []
if bad: print(f"STOP: slow GPU(s) {bad}; rent another pod (or MIN_TFLOPS=0 to go on)"); sys.exit(1)
PY
fi

echo "=== 3. self-test of the permutation bookkeeping (no weights)"
python3 -I block_order_selftest.py > "$LOGD/selftest.log" 2>&1 || die "block_order_selftest.py failed"
tail -1 "$LOGD/selftest.log" | sed 's/^/  /'

echo "=== 4. weights (safetensors only, one copy in $HF_HOME)"
python3 - $MODELS <<'PY' || die "download failed"
import sys, time
from huggingface_hub import snapshot_download
for rid in sys.argv[1:]:
    t0 = time.time()
    p = snapshot_download(repo_id=rid, max_workers=8,
        allow_patterns=["*.json", "*.safetensors", "*.txt", "*.model", "tokenizer*", "merges.txt", "vocab.json"])
    print(f"  {rid:<22} {time.time()-t0:5.0f}s  {p}")
PY
export HF_HUB_OFFLINE=1 TRANSFORMERS_OFFLINE=1

checkout() {   # verify one output file: setting 1, records, 24 Delta and 24 log P each, Delta = (logp - logp of reverse)/T
python3 -I - "$1" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["prefix_space"] is True and d["rearrange"] == "text", "wrong setting"
assert d["records"], "no records"
worst = 0.0
for r in d["records"]:
    P = r["perms"]; G = r["logp"]; assert len(P) == 24 and len(G) == 24, "not 24 arrangements"
    assert abs(P["0,1,2,3"] - r["sigma_written"]) < 1e-12, "perms vs sigma_written"
    for k, v in P.items():
        rk = ",".join(reversed(k.split(",")))
        worst = max(worst, abs((G[k] - G[rk]) / r["T"] - v))
assert worst < 1e-9, f"perms do not follow from logp ({worst})"
print(f"output check ok: {len(d['records'])} records with 24 Delta and 24 log P, max |Delta - from logp| {worst:.1e}")
PY
}

echo "=== 5. smoke run: gpt2 and Qwen3-4B-Base, 1 text per category of Opus46"
for m in gpt2 Qwen/Qwen3-4B-Base; do
  CUDA_VISIBLE_DEVICES=0 python3 block_order_pll.py --model "$m" --kind causal \
     --texts texts/fixed_text_Opus46.json --device cuda --dtype float32 --threads 2 \
     --max-perms 24 --rearrange text --limit 1 --out "$LOGD/smoke_$(echo $m | tr / _).json" \
     > "$LOGD/smoke_$(echo $m | tr / _).log" 2>&1 || die "smoke run failed for $m (see logs/)"
  checkout "$LOGD/smoke_$(echo $m | tr / _).json" | sed "s|^|  $m: |" || die "smoke output check failed"
done

echo "=== 6. queue"
# texts per task (Qwen3 on the 688-text corpus in 2 shards so the GPUs finish together)
per() { case "$1" in Qwen/*) echo 350 ;; gpt2-xl) echo 350 ;; *) echo 700 ;; esac; }
cost() { case "$1" in gpt2) echo 1 ;; gpt2-medium) echo 3 ;; gpt2-large) echo 6 ;; gpt2-xl) echo 10 ;; *) echo 27 ;; esac; }
if [ "$(find "$Q" -name '*.task' | wc -l)" -eq 0 ]; then
  for c in $CORPORA; do
    n=$(python3 -I -c "import json,sys; d=json.load(open(sys.argv[1])); print(len(d['causal_texts'])+len(d['noncausal_texts']))" "texts/fixed_text_$c.json")
    for m in $MODELS; do
      p=$(per "$m"); ns=$(( (n + p - 1) / p )); tag=$(echo "$m" | tr '/' '_')
      for i in $(seq 0 $((ns - 1))); do
        prio=$(printf "%07d" $(( 9999999 - n / ns * $(cost "$m") )))
        printf "%s\t%s\t%d\t%d\n" "$m" "$c" "$i" "$ns" > "$Q/todo/${prio}__${tag}__${c}__${i}-${ns}.task"
      done
    done
  done
fi
# tasks claimed by an earlier, interrupted start go back to the queue
for t in $(ls "$Q/claimed" 2>/dev/null); do mv "$Q/claimed/$t" "$Q/todo/$t"; done
rm -f "$RES"/*.tmp.*
echo "  todo $(ls "$Q/todo" | wc -l)  done $(ls "$Q/done" | wc -l)  GPUs $NG"

echo "=== 7. scoring ($(date))"
LOADLOCK="$WORK/.loadlock"; rmdir "$LOADLOCK" 2>/dev/null
claim() { local t; for t in $(ls "$Q/todo" 2>/dev/null | sort); do
            mv "$Q/todo/$t" "$Q/claimed/$t" 2>/dev/null && { echo "$t"; return 0; }; done; return 1; }
worker() {
  local g="$1" t m c si sn tag out tmp log t0 pid rc nf=0
  while t=$(claim); do
    IFS=$'\t' read -r m c si sn < "$Q/claimed/$t"; tag=$(echo "$m" | tr '/' '_')
    out="$RES/blkord_${tag}__${c}__${si}-${sn}.json"; tmp="$out.tmp.$g"; log="$LOGD/${t%.task}.log"
    if [ -s "$out" ]; then mv "$Q/claimed/$t" "$Q/done/$t"; continue; fi
    echo "  [gpu$g $(date +%H:%M:%S)] start $m $c $si/$sn"; t0=$(date +%s)
    while ! mkdir "$LOADLOCK" 2>/dev/null; do sleep 2; done     # one model load at a time
    CUDA_VISIBLE_DEVICES=$g OMP_NUM_THREADS=2 python3 block_order_pll.py --model "$m" --kind causal \
       --texts "texts/fixed_text_$c.json" --device cuda --dtype float32 --threads 2 \
       --max-perms 24 --rearrange text --shard "$si/$sn" ${LIMIT:+--limit "$LIMIT"} --out "$tmp" > "$log" 2>&1 &
    pid=$!
    while kill -0 "$pid" 2>/dev/null && ! grep -q '^# model=' "$log"; do sleep 2; done
    rmdir "$LOADLOCK"; wait "$pid"; rc=$?
    if [ "$rc" -eq 0 ] && checkout "$tmp" >> "$log" 2>&1; then
      mv "$tmp" "$out"; mv "$Q/claimed/$t" "$Q/done/$t"
      echo "  [gpu$g $(date +%H:%M:%S)] done  $m $c $si/$sn  ($(( $(date +%s) - t0 )) s)"
    else
      rm -f "$tmp"; mv "$Q/claimed/$t" "$Q/failed/$t"; nf=$((nf + 1))
      echo "  [gpu$g $(date +%H:%M:%S)] FAILED $m $c $si/$sn  (log: logs/${t%.task}.log)"
    fi
  done
  return $nf
}
pids=""; for g in $(seq 0 $((NG - 1))); do worker "$g" & pids="$pids $!"; done
for p in $pids; do wait "$p"; done
echo "  todo $(ls "$Q/todo" | wc -l)  done $(ls "$Q/done" | wc -l)  failed $(ls "$Q/failed" | wc -l)"
[ -z "$(ls "$Q/failed")" ] || die "some tasks failed: see logs/ ; to retry: mv queue/failed/* queue/todo/ && bash start_arlogp.sh"

echo "=== 8. completeness"
python3 -I - $MODELS <<'PY' || exit 1
import glob, json, sys
EXP = {"graphcorpus": 688, "graphcorpus_gpt": 159, "Opus46": 200, "GPT54": 200, "GPT56": 200, "Gemini31": 200, "Fable5": 200}
bad = 0
for m in sys.argv[1:]:
    tag = m.replace("/", "_"); row = []
    for c, n in EXP.items():
        keys = [(r["category"], r["index"]) for f in glob.glob(f"results_arlogp/blkord_{tag}__{c}__*-*.json")
                for r in json.load(open(f))["records"]]
        ok = len(keys) == n and len(set(keys)) == n; bad += not ok
        row.append(f"{c} {len(keys)}{'' if ok else '!'}")
    print(f"  {m:<20} " + "  ".join(row))
if bad: print("STOP: incomplete (marked !) -- fine only for a LIMIT trial"); sys.exit(1)
PY

echo "=== 9. pack"
{ echo "date $(date)"; nvidia-smi --query-gpu=index,name,driver_version --format=csv,noheader
  python3 -c "import sys,torch,transformers; print('python',sys.version.split()[0],'torch',torch.__version__,'transformers',transformers.__version__)"
  for m in $MODELS; do echo "$m $(ls "$HF_HOME/hub/models--$(echo $m | sed 's|/|--|g')/snapshots/")"; done
  md5sum block_order_pll.py pll_sigma.py aoar_core.py order_intervention.py
} > "$LOGD/environment.txt"
# unpacks as arlogp_run/ (results/, logs_runpod/, MD5SUMS_results.txt); put it in pca24/
mkdir -p pack/arlogp_run && rm -rf pack/arlogp_run/* && cp -r results_arlogp pack/arlogp_run/results && cp -r logs pack/arlogp_run/logs_runpod
(cd pack/arlogp_run && find results -type f | sort | xargs md5sum > MD5SUMS_results.txt)
tar czf arlogp_results.tgz -C pack arlogp_run
ls -la arlogp_results.tgz; md5sum arlogp_results.tgz
echo "=== finished $(date). Download arlogp_results.tgz, then terminate the pod."
