#!/bin/bash
# Progress of rented_run_prefix_all.sh, without touching any log.
cd "$(dirname "$0")"
echo "== run.log (last lines) =="; tail -4 run.log 2>/dev/null
for f in logs/A_gpu*.log logs/B_gpu*.log; do
    [ -f "$f" ] || continue
    echo "== $f =="; grep -E "^---|#   |done|Error|error|wrote" "$f" | tail -3
done
echo "== files =="; echo "delta: $(ls results_delta 2>/dev/null | wc -l)   sigma: $(ls results_sigma 2>/dev/null | wc -l)"
echo "== GPUs =="; nvidia-smi --query-gpu=index,utilization.gpu,memory.used --format=csv,noheader
echo "== processes =="; echo "python running: $(pgrep -fc 'block_order_pll.py|block_sigma_fb.py' || true)"
