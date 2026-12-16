#!/bin/bash
#=====================================================================
# Measure, before the 96-core run, how fast setting-1 Delta_block runs on a
# CPU node of the PBS cluster: Qwen/Qwen3-4B-Base and gpt2-xl, 3 texts per category of the
# Claude-Gemini corpus (6 texts each; its texts are the longest of the seven
# corpora, so the estimate errs on the slow side), 6 threads as one worker of
# a d1big job.  Prints seconds per text (model loading excluded) and the
# wall time that the queue of submit_delta1.sh would then need.
#
# Submitted by:  bash pca24/submit_delta1.sh smoke     (log in pca24/delta1/smoke/)
#=====================================================================
#PBS -q SMALL
#PBS -l select=1:ncpus=12:mem=46gb:Qlist=SMALL
#PBS -l walltime=02:00:00
#PBS -N d1smoke
#PBS -j oe

set -u
: "${D1:?}" "${REPO:?}"
: "${PYENV:=module}"; : "${MODULE:=pytorch/2.4.1}"; : "${CONDA_ENV:=base}"; : "${VENV:=$HOME/venv-aoar}"
: "${HF_HOME:=$HOME/.cache/huggingface}"
: "${SMOKE_MODELS:=Qwen/Qwen3-4B-Base gpt2-xl}"; : "${T:=6}"; : "${NLIM:=3}"
: "${BLKORD_PY:=block_order_pll.py}"      # replaced only by the local test
if [ "$PYENV" != "none" ]; then
  source /etc/profile.d/modules.sh
  case "$PYENV" in
    conda) . "$HOME/miniconda3/etc/profile.d/conda.sh"; conda activate "$CONDA_ENV" ;;
    module) module load "$MODULE" ;;
    venv) module load Python/3.13.7; . "$VENV/bin/activate" ;;
  esac
fi
export HF_HOME HF_HUB_OFFLINE=1 TRANSFORMERS_OFFLINE=1 TOKENIZERS_PARALLELISM=false SIGMA_PREFIX_SPACE=1
SD="$D1/smoke"; mkdir -p "$SD"
cd "$REPO/order-intervention" || exit 1
echo "=== d1smoke ${PBS_JOBID:-local}  host $(hostname)  $(date)  ($T threads)"
grep -m1 "model name" /proc/cpuinfo
python3 -I -c "import torch, transformers; print('torch', torch.__version__, ' transformers', transformers.__version__)"
grep -q '"perms":' "$BLKORD_PY" || { echo "ERROR: block_order_pll.py does not store perms (git apply pca24/blkord_perms.patch)"; exit 1; }
for m in $SMOKE_MODELS; do
  tag=$(echo "$m" | tr '/' '_'); log="$SD/smoke_$tag.log"; out="$SD/smoke_$tag.json"
  t0=$(date +%s)
  OMP_NUM_THREADS=$T MKL_NUM_THREADS=$T python3 "$BLKORD_PY" --model "$m" --kind causal \
     --texts "$REPO/correction/data/inputs/fixed_text_graphcorpus.json" --device cpu --dtype float32 \
     --threads "$T" --max-perms 24 --rearrange text --limit "$NLIM" --out "$out" > "$log" 2>&1 &
  pid=$!
  while kill -0 "$pid" 2>/dev/null && ! grep -q '^# model=' "$log"; do sleep 1; done
  t1=$(date +%s); wait "$pid"; rc=$?; t2=$(date +%s)
  if [ "$rc" -ne 0 ]; then echo "  $m: FAILED (see $log)"; tail -3 "$log"; continue; fi
  n=$(python3 -I -c "import json,sys; d=json.load(open(sys.argv[1])); r=d['records']; assert all(len(x['perms'])==24 for x in r); print(len(r))" "$out") \
    || { echo "  $m: output without perms"; continue; }
  awk -v m="$m" -v l=$((t1 - t0)) -v s=$((t2 - t1)) -v n="$n" 'BEGIN{
    p = s / n; printf "  %-20s load %4d s   %6.1f s per text (%d texts)\n", m, l, p, n;
    if (m ~ /Qwen/) printf "  -> Qwen3-4B-Base, 1847 texts on 12 workers of 6 threads (6 d1big jobs): about %.1f h\n", 1847 * p / 12 / 3600;
    else printf "  -> %s, 1847 texts on 8 workers of 3 threads (2 d1small jobs; 3 threads are slower than 6): at least %.1f h\n", m, 1847 * p / 8 / 3600 }'
done
echo "(gpt2, gpt2-medium and gpt2-large together cost about as much as gpt2-xl, from the runs of results_blkord_sagawa on the PBS cluster)"
echo "=== done $(date)"
