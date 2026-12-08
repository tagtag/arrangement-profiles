#!/bin/bash
#=====================================================================
# The missing Delta computations, on all GPUs of the pod, no leading space:
#   2-a  (SIGMA_PREFIX_SPACE=0, --rearrange blocks): tokenize the written text,
#        rearrange the sentences as token sequences.
#   2-b  (SIGMA_PREFIX_SPACE=0, --rearrange text): rearrange the sentences as
#        strings, join with one space, tokenize.
# Tasks: gpt2, gpt2-medium, gpt2-large, gpt2-xl, Qwen3-4B-Base on our two corpora,
# both ways; Qwen3-4B-Base on Ref. [1]'s five corpora, 2-b (its 2-a is the first
# version's result). 25 tasks, taken one at a time from a shared queue.
# First: the tokenizer check (retok_regression.py) on our two corpora.
#
# Start:    bash start_ab.sh        Progress: bash status_ab.sh
# Results:  results_delta_2a/  results_delta_2b/  logs/  -> ab_results.tgz
#=====================================================================
set -euo pipefail
WORK="${WORK:-$PWD}"
export HF_HOME="$WORK/hf"
export SIGMA_PREFIX_SPACE=0
NGPU="${NGPU:-$(nvidia-smi --query-gpu=name --format=csv,noheader | wc -l)}"
MODELS="gpt2 gpt2-medium gpt2-large gpt2-xl Qwen/Qwen3-4B-Base"
OURS="graphcorpus graphcorpus_gpt"
SAGAWA="Opus46 GPT54 GPT56 Gemini31 Fable5"
MIN_TFLOPS="${MIN_TFLOPS:-40}"
mkdir -p "$WORK/results_delta_2a" "$WORK/results_delta_2b" "$WORK/logs"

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

echo; echo "=== 2. self-test (no weights) ==="
python3 -I block_order_selftest.py | tail -2

echo; echo "=== 3. texts ==="
for c in $OURS $SAGAWA; do
    t="$WORK/fixed_text_${c}.json"
    [ -f "$t" ] || { echo "missing $t"; exit 1; }
    python3 -c "import json,sys; d=json.load(open(sys.argv[1])); print('  $c:', len(d['causal_texts']), '+', len(d['noncausal_texts']))" "$t"
    md5sum "$t"
done

echo; echo "=== 4. tokenizer check on our corpora (all texts) ==="
for c in $OURS; do
    echo "== $c"
    python3 retok_regression.py "$WORK/fixed_text_${c}.json" gpt2 Qwen/Qwen3-4B-Base \
        GSAI-ML/LLaDA-8B-Base GSAI-ML/iLLaDA-8B-Base bert-base-uncased --limit 100000 2>/dev/null
done | tee "$WORK/logs/regression_ours.log"

echo; echo "=== 5. weights ==="
python3 - $MODELS <<'PY'
import sys, time
from huggingface_hub import snapshot_download
pat = ["*.json", "*.safetensors", "*.py", "*.txt", "*.model", "*.tiktoken", "merges.txt", "vocab.*", "tokenizer*"]
for rid in sys.argv[1:]:
    t0 = time.time(); snapshot_download(repo_id=rid, max_workers=8, allow_patterns=pat)
    print(f"  {rid}: {time.time()-t0:.0f}s")
PY
fi
export HF_HUB_OFFLINE=1 TRANSFORMERS_OFFLINE=1 TOKENIZERS_PARALLELISM=false

echo; echo "=== 6. Delta, no leading space: 2-a (blocks) and 2-b (text) ==="
Q="$WORK/logs/queue.txt"; : > "$Q"
# largest first, so the long Qwen tasks start early
for c in $OURS; do for way in 2a 2b; do echo "Qwen/Qwen3-4B-Base|$c|$way" >> "$Q"; done; done
for c in $SAGAWA; do echo "Qwen/Qwen3-4B-Base|$c|2b" >> "$Q"; done
for m in gpt2-xl gpt2-large gpt2-medium gpt2; do for c in $OURS; do for way in 2a 2b; do
    echo "$m|$c|$way" >> "$Q"; done; done; done
echo "  $(wc -l < "$Q") tasks over $NGPU GPU(s)"
echo 0 > "$WORK/logs/queue.next"
next_task() {   # atomically take the next line number
    ( flock 9
      n=$(cat "$WORK/logs/queue.next"); echo $((n + 1)) > "$WORK/logs/queue.next"; echo "$n"
    ) 9> "$WORK/logs/queue.lock"
}
pids=""
for ((g = 0; g < NGPU; g++)); do
    (
        while true; do
            n=$(next_task)
            line=$(sed -n "$((n + 1))p" "$Q")
            [ -n "$line" ] || break
            IFS='|' read -r m c way <<< "$line"
            arr=blocks; [ "$way" = 2b ] && arr=text
            out="$WORK/results_delta_$way/blkord_$(echo "$m" | tr '/' '_')__${c}__0-1.json"
            [ -f "$out" ] && { echo "exists: $out"; continue; }
            echo "--- GPU $g: $m on $c, $way (rearrange=$arr, no leading space) ---"
            CUDA_VISIBLE_DEVICES=$g python3 -I block_order_pll.py --model "$m" --kind causal \
                --texts "$WORK/fixed_text_${c}.json" --device cuda --dtype float32 \
                --max-batch 32 --max-perms 24 --rearrange "$arr" --out "$out"
        done
        echo "GPU $g done"
    ) > "$WORK/logs/gpu${g}.log" 2>&1 &
    pids="$pids $!"; sleep 5
done
fail=0; for p in $pids; do wait "$p" || fail=1; done
[ "$fail" -eq 0 ] || { echo "ERROR; see logs/gpu*.log"; exit 1; }
echo "  2-a: $(ls "$WORK/results_delta_2a" | wc -l) files, 2-b: $(ls "$WORK/results_delta_2b" | wc -l) files"

echo; echo "=== 7. pack ==="
tar czf "$WORK/ab_results.tgz" -C "$WORK" results_delta_2a results_delta_2b logs
ls -la "$WORK/ab_results.tgz"
echo "ALL DONE"
