#!/bin/bash
# Start rented_run_arlogp.sh in the background (survives a dropped ssh session).
# Log: run.log in this folder (appended).  Refuses to start a second copy.
cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1
if [ -f run.pid ] && kill -0 "$(cat run.pid)" 2>/dev/null; then
  echo "already running (pid $(cat run.pid)); watch with: bash status_arlogp.sh"; exit 1
fi
nohup bash rented_run_arlogp.sh >> run.log 2>&1 &
echo $! > run.pid
echo "started (pid $(cat run.pid)); log: $(pwd)/run.log; watch with: bash status_arlogp.sh"
