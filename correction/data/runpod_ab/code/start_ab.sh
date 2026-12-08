#!/bin/bash
# Start rented_run_delta_ab.sh in the background (survives closing the terminal).
cd "$(dirname "$0")"
if pgrep -f rented_run_delta_ab.sh > /dev/null; then echo "already running"; exit 1; fi
nohup bash rented_run_delta_ab.sh >> run.log 2>&1 &
echo "started (PID $!). Progress: bash status_ab.sh"
