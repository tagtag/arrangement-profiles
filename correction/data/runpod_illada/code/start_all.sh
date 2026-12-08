#!/bin/bash
# Start rented_run_prefix_all.sh in the background (survives the terminal closing),
# output appended to run.log; refuses to start a second copy.
cd "$(dirname "$0")"
if pgrep -f rented_run_prefix_all.sh > /dev/null; then
    echo "already running; not starting a second copy"; exit 1
fi
nohup bash rented_run_prefix_all.sh >> run.log 2>&1 &
echo "started (PID $!). Progress: bash status_all.sh"
