#!/bin/bash
# Progress of rented_run_sigblk.sh
cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1
if [ -f run.pid ] && kill -0 "$(cat run.pid)" 2>/dev/null; then echo "running (pid $(cat run.pid))"; else echo "not running"; fi
for s in todo claimed done failed; do printf "  %-8s %4d\n" "$s" "$(ls queue/$s 2>/dev/null | wc -l)"; done
ls queue/claimed 2>/dev/null | sed 's/^/    now: /'
ls queue/failed 2>/dev/null | sed 's/^/    FAILED: /'
grep -h "estimate:" run.log 2>/dev/null | tail -1
nvidia-smi --query-gpu=index,utilization.gpu,memory.used,temperature.gpu --format=csv,noheader 2>/dev/null | sed 's/^/  gpu /'
echo "--- last lines of run.log"; tail -n 8 run.log 2>/dev/null
[ -f sigblk_results.tgz ] && { echo "--- deliverable"; ls -la sigblk_results.tgz; md5sum sigblk_results.tgz; }
