#!/bin/bash
# Progress of rented_run_delta_ab.sh.
cd "$(dirname "$0")"
echo "== run.log (last lines) =="; tail -4 run.log 2>/dev/null
for f in logs/gpu*.log; do [ -f "$f" ] || continue; echo "== $f =="; grep -E "^---|wrote|done|Error|error" "$f" | tail -2; done
n=$(cat logs/queue.next 2>/dev/null || echo 0); t=$(wc -l < logs/queue.txt 2>/dev/null || echo 25)
echo "== tasks taken: $n of $t   files: 2-a $(ls results_delta_2a 2>/dev/null | wc -l), 2-b $(ls results_delta_2b 2>/dev/null | wc -l)"
echo "== GPUs =="; nvidia-smi --query-gpu=index,utilization.gpu,memory.used --format=csv,noheader
