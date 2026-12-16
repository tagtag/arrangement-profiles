#!/bin/bash
#=====================================================================
# Recompute Delta_block of setting 1 (leading space) for the five
# autoregressive models on the seven corpora, storing all 24 arrangements,
# on the SMALL queue with 96 cores (8 jobs x 12 cores), then check the values
# against the stored setting-1 results and run the PCA of these sources.
#
#   bash pca24/submit_delta1.sh check     login node: code version, Python
#                                         packages, Qwen3 support, model cache
#   bash pca24/submit_delta1.sh smoke     one short job: seconds per text of
#                                         Qwen3-4B-Base and gpt2-xl on this CPU
#                                         (log in pca24/delta1/smoke/)
#   bash pca24/submit_delta1.sh plan      write the task queue (pca24/delta1/queue)
#   bash pca24/submit_delta1.sh submit    8 worker jobs + 1 final job (check + PCA)
#   bash pca24/submit_delta1.sh status    queue counts and running jobs
#   bash pca24/submit_delta1.sh requeue   put claimed (when no job runs) and
#                                         failed tasks back into the queue
#   bash pca24/submit_delta1.sh final     only the final job (check + PCA), for
#                                         results computed elsewhere (RunPod:
#                                         delta1_results.tgz unpacked into pca24/)
#
# Settings (environment):  HF_HOME (default $HOME/.cache/huggingface),
#   PYENV=module|conda|venv (default module, MODULE=pytorch/2.4.1),
#   NBIG=6 NSMALL=2 (jobs of each class; 12 cores each),
#   RSCRIPT (default $HOME/miniconda3/envs/r_env/bin/Rscript).
#=====================================================================
set -u
PCA24="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$PCA24/.." && pwd)"
D1="${D1:-$PCA24/delta1}"
Q="$D1/queue"
: "${HF_HOME:=$HOME/.cache/huggingface}"
: "${PYENV:=module}"; : "${MODULE:=pytorch/2.4.1}"; : "${CONDA_ENV:=base}"; : "${VENV:=$HOME/venv-aoar}"
: "${NBIG:=6}"; : "${NSMALL:=2}"
: "${RSCRIPT:=$HOME/miniconda3/envs/r_env/bin/Rscript}"
: "${QSUB:=qsub}"                         # replaced only by the local test

# model : texts per task : relative cost per text (gpt2 = 1; CPU times on the PBS
# cluster of results_blkord_sagawa for the gpt2 ladder, Qwen3-4B-Base assumed)
MODELS="gpt2:700:1 gpt2-medium:300:2.8 gpt2-large:150:5.6 gpt2-xl:80:9.9 Qwen/Qwen3-4B-Base:40:27"
CORPORA="graphcorpus graphcorpus_gpt Opus46 GPT54 GPT56 Gemini31 Fable5"

pyenv() {
  [ "$PYENV" = none ] && return 0
  source /etc/profile.d/modules.sh 2>/dev/null
  case "$PYENV" in
    conda) . "$HOME/miniconda3/etc/profile.d/conda.sh"; conda activate "$CONDA_ENV" ;;
    module) module load "$MODULE" ;;
    venv) module load Python/3.13.7; . "$VENV/bin/activate" ;;
  esac
}
texts_of() {
  case "$1" in
    graphcorpus|graphcorpus_gpt) echo "$REPO/correction/data/inputs/fixed_text_$1.json" ;;
    *) echo "$REPO/order-intervention/fixed_text_$1.json" ;;
  esac
}
ntexts() { python3 -I -c "import json,sys; d=json.load(open(sys.argv[1])); print(len(d['causal_texts'])+len(d['noncausal_texts']))" "$1"; }

cmd="${1:-}"
case "$cmd" in
check)
  pyenv
  echo "=== block_order_pll.py"
  md5=$(md5sum "$REPO/order-intervention/block_order_pll.py" | cut -d' ' -f1)
  case "$md5" in
    0f50f4e4710773808a14e64eb1635d3e) echo "  $md5  RunPod 2A/2B version: stores perms  OK" ;;
    0db9277438580cd2dac79f11bffff9d2) echo "  $md5  GitHub version + pca24/blkord_perms.patch: stores perms  OK" ;;
    5d2ac5337e19c2ed065e9cf3ceb52988) echo "  $md5  GitHub version: does NOT store perms -> cd $REPO && git apply pca24/blkord_perms.patch" ;;
    *) echo "  $md5  unknown version" ;;
  esac
  echo "=== Python ($PYENV)"
  python3 -I - <<'PY'
import sys
print("  python", sys.version.split()[0])
try:
    import torch, transformers
    print("  torch", torch.__version__, " transformers", transformers.__version__)
    from transformers.models.auto.modeling_auto import MODEL_FOR_CAUSAL_LM_MAPPING_NAMES as M
    print("  Qwen3 supported by this transformers:", "qwen3" in M, "(needs transformers >= 4.51)")
except Exception as e:
    print("  ERROR:", e)
PY
  echo "=== model cache HF_HOME=$HF_HOME"
  HF_HUB_OFFLINE=1 python3 -I - $(for m in $MODELS; do echo "${m%%:*}"; done) <<'PY'
import sys
from huggingface_hub import snapshot_download
for rid in sys.argv[1:]:
    try:
        p = snapshot_download(repo_id=rid, local_files_only=True); print(f"  ok      {rid}")
    except Exception:
        print(f"  MISSING {rid}")
PY
  echo "  (fetch missing ones on the login node, e.g."
  echo "   cd $REPO/order-intervention && HF_HOME=$HF_HOME MODELS=\"Qwen/Qwen3-4B-Base\" sh icr_prefetch_pll_models.sh )"
  echo "=== R: $RSCRIPT"; "$RSCRIPT" --version 2>&1 | head -1
  ;;
plan)
  if [ -d "$Q" ] && [ "$(find "$Q/todo" "$Q/claimed" -name '*.task' 2>/dev/null | wc -l)" -gt 0 ]; then
    echo "a queue exists in $Q (use status / requeue, or remove $D1 to start again)"; exit 1
  fi
  pyenv
  mkdir -p "$Q/todo/big" "$Q/todo/small" "$Q/claimed" "$Q/done" "$Q/failed" "$D1/results" "$D1/logs"
  ntask=0; tot=0
  for c in $CORPORA; do
    n=$(ntexts "$(texts_of "$c")") || exit 1
    for spec in $MODELS; do
      m=${spec%%:*}; rest=${spec#*:}; per=${rest%%:*}; w=${rest#*:}
      cls=small; case "$m" in Qwen/*) cls=big ;; esac
      ns=$(( (n + per - 1) / per ))
      for i in $(seq 0 $((ns - 1))); do
        k=$(( (n - i + ns - 1) / ns ))                  # texts in shard i
        cost=$(awk -v k="$k" -v w="$w" 'BEGIN{printf "%d", k*w}')
        prio=$(printf "%07d" $((9999999 - cost)))       # larger tasks first
        tag=$(echo "$m" | tr '/' '_')
        printf "%s\t%s\t%d\t%d\n" "$m" "$c" "$i" "$ns" > "$Q/todo/$cls/${prio}__${tag}__${c}__${i}-${ns}.task"
        ntask=$((ntask + 1)); tot=$((tot + cost))
      done
    done
  done
  echo "planned $ntask tasks (big $(ls "$Q/todo/big" | wc -l), small $(ls "$Q/todo/small" | wc -l)); total cost $tot gpt2-text units"
  ;;
submit)
  [ -d "$Q/todo" ] || { echo "no queue: run plan first"; exit 1; }
  mkdir -p "$D1/logs" "$PCA24/out/logs"
  V="D1=$D1,REPO=$REPO,HF_HOME=$HF_HOME,PYENV=$PYENV,MODULE=$MODULE,CONDA_ENV=$CONDA_ENV,VENV=$VENV"
  ids=""
  for k in $(seq 1 "$NBIG"); do
    id=$($QSUB -N d1big -o "$D1/logs/" -v "CLASS=big,$V" "$PCA24/pbs/delta1_job.sh") || exit 1; ids="$ids:$id"; echo "  big   $id"
  done
  for k in $(seq 1 "$NSMALL"); do
    id=$($QSUB -N d1small -o "$D1/logs/" -v "CLASS=small,$V" "$PCA24/pbs/delta1_job.sh") || exit 1; ids="$ids:$id"; echo "  small $id"
  done
  fid=$($QSUB -N d1final -o "$PCA24/out/logs/" -W "depend=afterany$ids" \
          -v "REPO=$REPO,PCA24=$PCA24,D1=$D1,SOURCES=delta1_*,FINAL_DELTA1=1,RSCRIPT=$RSCRIPT" \
          "$PCA24/pbs/pca24_job.sh") || exit 1
  echo "  final $fid (check against stored setting-1 values, then PCA of delta1_*)"
  { echo "DELTA1_JOBS=${ids#:}"; echo "DELTA1_FINAL=$fid"; echo "D1=$D1"; echo "HF_HOME=$HF_HOME"; } > "$D1/submission.env"
  ;;
smoke)
  mkdir -p "$D1/smoke"
  id=$($QSUB -N d1smoke -o "$D1/smoke/" \
          -v "D1=$D1,REPO=$REPO,HF_HOME=$HF_HOME,PYENV=$PYENV,MODULE=$MODULE,CONDA_ENV=$CONDA_ENV,VENV=$VENV" \
          "$PCA24/pbs/delta1_smoke.sh") || exit 1
  echo "submitted $id; when it ends: cat $D1/smoke/d1smoke.o*"
  ;;
final)
  ls "$D1"/results/blkord_*.json > /dev/null 2>&1 || { echo "no results in $D1/results"; exit 1; }
  mkdir -p "$PCA24/out/logs"
  fid=$($QSUB -N d1final -o "$PCA24/out/logs/" \
          -v "REPO=$REPO,PCA24=$PCA24,D1=$D1,SOURCES=delta1_*,FINAL_DELTA1=1,RSCRIPT=$RSCRIPT" \
          "$PCA24/pbs/pca24_job.sh") || exit 1
  echo "submitted $fid: check against the stored setting-1 values ($PCA24/out/check_delta1.txt), then PCA of delta1_*"
  ;;
status)
  for s in todo/big todo/small claimed done failed; do printf "  %-11s %4d\n" "$s" "$(ls "$Q/$s" 2>/dev/null | wc -l)"; done
  ls "$Q/claimed" 2>/dev/null | sed 's/^/    running: /'
  ls "$Q/failed" 2>/dev/null | sed 's/^/    FAILED: /'
  command -v qstat >/dev/null && qstat -u "$USER" 2>/dev/null | grep -E "d1big|d1small|d1final" || true
  ;;
requeue)
  if command -v qstat >/dev/null && qstat -u "$USER" 2>/dev/null | grep -qE "d1big|d1small"; then
    echo "delta1 jobs are still queued or running; requeueing only failed tasks"; from="failed"
  else from="claimed failed"; fi
  n=0
  for s in $from; do
    for t in $(ls "$Q/$s" 2>/dev/null); do
      case "$t" in *Qwen*) cls=big ;; *) cls=small ;; esac
      mv "$Q/$s/$t" "$Q/todo/$cls/$t"; n=$((n + 1))
    done
  done
  rm -f "$D1"/results/*.tmp.* 2>/dev/null
  echo "requeued $n task(s); now: bash $0 submit"
  ;;
*)
  sed -n '2,28p' "$0"; exit 1 ;;
esac
