#!/bin/bash
#=====================================================================
# Everything that still needs a GPU, under Ref. [1]'s tokenization convention
# (a leading space before the text, SIGMA_PREFIX_SPACE=1), on all GPUs of the pod.
#
# Phase A  Delta (block_order_pll.py, autoregressive):
#            gpt2, gpt2-medium, gpt2-large, gpt2-xl, Qwen3-4B-Base on the
#            graph-defined corpora (graphcorpus, graphcorpus_gpt), and
#            Qwen3-4B-Base on Ref. [1]'s five corpora (the gpt2 ladder on
#            those was run on ICR). float32, as Ref. [1].
# Phase B  sigma (block_sigma_fb.py, LLaDA-8B-Base, bfloat16) on all seven
#            corpora, each GPU taking shard g/N of every corpus.
# Tasks of phase A are dealt round-robin to the GPUs; phase B starts when A ends.
#
# Start:    bash start_all.sh        Progress: bash status_all.sh
# Masked model only (e.g. iLLaDA):
#   SKIP_A=1 LLADA=GSAI-ML/iLLaDA-8B-Base LLADA_MASK=5 bash start_all.sh
# Results:  results_delta/  results_sigma/  -> prefix_results.tgz at the end.
#=====================================================================
set -euo pipefail
WORK="${WORK:-$PWD}"
export SIGMA_PREFIX_SPACE=1
export HF_HOME="$WORK/hf"
NGPU="${NGPU:-$(nvidia-smi --query-gpu=name --format=csv,noheader | wc -l)}"
AR_MODELS="${AR_MODELS:-gpt2 gpt2-medium gpt2-large gpt2-xl Qwen/Qwen3-4B-Base}"
OURS="${OURS:-graphcorpus graphcorpus_gpt}"
SAGAWA="${SAGAWA:-Opus46 GPT54 GPT56 Gemini31 Fable5}"
LLADA="${LLADA:-GSAI-ML/LLaDA-8B-Base}"
LLADA_MASK="${LLADA_MASK:-126336}"
MIN_TFLOPS="${MIN_TFLOPS:-40}"
mkdir -p "$WORK/results_delta" "$WORK/results_sigma" "$WORK/logs"

echo "=== 0. GPUs ($NGPU) ==="
nvidia-smi --query-gpu=index,name,temperature.gpu,power.draw,power.limit,clocks.sm,clocks.max.sm --format=csv || true

if [ "${SKIP_SETUP:-0}" != "1" ]; then
echo; echo "=== 1. dependencies ==="
pip install --quiet -U "transformers>=4.45,<5" huggingface_hub scipy numpy
python3 -c "import torch, transformers; print('torch', torch.__version__, 'transformers', transformers.__version__)"

echo; echo "=== 1b. GPU health (bf16 matmul, stop below $MIN_TFLOPS TFLOPS) ==="
MIN_TFLOPS="$MIN_TFLOPS" python3 - <<'PY'
import os, sys, time, torch
thr = float(os.environ["MIN_TFLOPS"]); N, reps, slow = 8192, 30, []
for g in range(torch.cuda.device_count()):
    with torch.cuda.device(g):
        a = torch.randn(N, N, device="cuda", dtype=torch.bfloat16); b = torch.randn_like(a)
        for _ in range(5): a @ b
        torch.cuda.synchronize(); t0 = time.time()
        for _ in range(reps): a @ b
        torch.cuda.synchronize()
        tf = 2 * N ** 3 * reps / (time.time() - t0) / 1e12
        print(f"  gpu{g} {torch.cuda.get_device_name(g)}: {tf:.0f} TFLOPS")
        if tf < thr: slow.append(g)
        del a, b; torch.cuda.empty_cache()
if slow:
    print(f"ERROR: GPU(s) {slow} below {thr:.0f} TFLOPS; terminate this pod and rent another"); sys.exit(1)
PY

echo; echo "=== 2. self-tests (no weights) ==="
python3 -I block_order_selftest.py | tail -2
python3 -I block_sigma_fb_selftest.py | tail -1

echo; echo "=== 3. texts ==="
for c in $OURS $SAGAWA; do
    t="$WORK/fixed_text_${c}.json"
    [ -f "$t" ] || { echo "missing $t"; exit 1; }
    python3 -c "import json,sys; d=json.load(open(sys.argv[1])); print('  $c:', len(d['causal_texts']), '+', len(d['noncausal_texts']))" "$t"
    md5sum "$t"
done

echo; echo "=== 4. weights ==="
WEIGHTS="$LLADA"; [ "${SKIP_A:-0}" = "1" ] || WEIGHTS="$AR_MODELS $LLADA"
python3 - $WEIGHTS <<'PY'
import sys, time
from huggingface_hub import snapshot_download
for rid in sys.argv[1:]:
    t0 = time.time(); snapshot_download(repo_id=rid, max_workers=8, allow_patterns=["*.json","*.safetensors","*.py","*.txt","*.model","*.tiktoken","merges.txt","vocab.*","tokenizer*"])
    print(f"  {rid}: {time.time()-t0:.0f}s")
PY
fi
export HF_HUB_OFFLINE=1 TRANSFORMERS_OFFLINE=1 TOKENIZERS_PARALLELISM=false

if [ "${SKIP_A:-0}" = "1" ]; then
echo; echo "=== 5. phase A skipped (SKIP_A=1) ==="
else
echo; echo "=== 5. phase A: Delta, autoregressive, leading space ==="
tasks=()
for m in $AR_MODELS; do for c in $OURS; do tasks+=("$m|$c"); done; done
for c in $SAGAWA; do tasks+=("Qwen/Qwen3-4B-Base|$c"); done
echo "  ${#tasks[@]} tasks over $NGPU GPU(s)"
pids=""
for ((g = 0; g < NGPU; g++)); do
    (
        for ((k = g; k < ${#tasks[@]}; k += NGPU)); do
            m="${tasks[$k]%%|*}"; c="${tasks[$k]##*|}"
            out="$WORK/results_delta/blkord_$(echo "$m" | tr '/' '_')__${c}__0-1.json"
            [ -f "$out" ] && { echo "exists: $out"; continue; }
            echo "--- GPU $g: $m on $c ---"
            CUDA_VISIBLE_DEVICES=$g python3 -I block_order_pll.py --model "$m" --kind causal \
                --texts "$WORK/fixed_text_${c}.json" --device cuda --dtype float32 \
                --max-batch 32 --max-perms 24 --out "$out"
        done
        echo "GPU $g phase A done"
    ) > "$WORK/logs/A_gpu${g}.log" 2>&1 &
    pids="$pids $!"; sleep 5
done
fail=0; for p in $pids; do wait "$p" || fail=1; done
[ "$fail" -eq 0 ] || { echo "ERROR in phase A; see logs/A_gpu*.log"; exit 1; }
echo "  phase A done: $(ls "$WORK/results_delta" | wc -l) files"
fi

echo; echo "=== 6. phase B: sigma, LLaDA, leading space, shard g/$NGPU of each corpus ==="
pids=""
for ((g = 0; g < NGPU; g++)); do
    (
        for c in $OURS $SAGAWA; do
            out="$WORK/results_sigma/sigfb_$(basename "$LLADA")__${c}__${g}-${NGPU}.json"
            [ -f "$out" ] && { echo "exists: $out"; continue; }
            echo "--- GPU $g: $c, shard $g/$NGPU ---"
            CUDA_VISIBLE_DEVICES=$g python3 -I block_sigma_fb.py --model "$LLADA" \
                --mask-token-id "$LLADA_MASK" --texts "$WORK/fixed_text_${c}.json" \
                --device cuda --dtype bfloat16 --max-batch 32 --max-perms 24 \
                --shard "$g/$NGPU" --out "$out"
        done
        echo "GPU $g phase B done"
    ) > "$WORK/logs/B_gpu${g}.log" 2>&1 &
    pids="$pids $!"; sleep 20
done
fail=0; for p in $pids; do wait "$p" || fail=1; done
[ "$fail" -eq 0 ] || { echo "ERROR in phase B; see logs/B_gpu*.log"; exit 1; }

echo; echo "=== 7. pack ==="
tar czf "$WORK/prefix_results.tgz" -C "$WORK" results_delta results_sigma logs
ls -la "$WORK/prefix_results.tgz"
echo "ALL DONE"
