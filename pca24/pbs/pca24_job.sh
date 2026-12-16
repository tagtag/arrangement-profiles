#!/bin/bash
#=====================================================================
# PCA of the 24 values of each written text (R/pca24_run.R), SMALL queue.
# The PCA itself takes seconds per source; one 12-core job runs all sources
# in parallel (one R process per source).
#
#   qsub -v REPO=...,PCA24=...[,SOURCES=all][,OUT=...] pca24_job.sh
#   (normally through submit_pca24.sh or submit_delta1.sh)
#
# FINAL_DELTA1=1 (set by submit_delta1.sh for the job that follows the
# recomputation): first report the task queue and compare the recomputed
# setting-1 values with the stored ones (R/pca24_check_delta1.R); the PCA of
# the delta1_* sources runs only if every task is done.
#=====================================================================
#PBS -q SMALL
#PBS -l select=1:ncpus=12:mem=24gb:Qlist=SMALL
#PBS -l walltime=02:00:00
#PBS -N pca24
#PBS -j oe

set -u
: "${REPO:?}" "${PCA24:?}"
: "${SOURCES:=all}"; : "${OUT:=$PCA24/out}"; : "${FINAL_DELTA1:=0}"
: "${RSCRIPT:=$HOME/miniconda3/envs/r_env/bin/Rscript}"
NC="${NCPUS:-12}"
cd "$PCA24" || exit 1
mkdir -p "$OUT/logs"
echo "=== pca24 job ${PBS_JOBID:-local}  host $(hostname)  $(date)  cores $NC"
"$RSCRIPT" --version 2>&1 | head -1

"$RSCRIPT" R/pca24_run.R --selftest || { echo "ERROR: selftest failed"; exit 1; }

if [ "$FINAL_DELTA1" = 1 ]; then
  : "${D1:?}"
  Q="$D1/queue"
  if [ -d "$Q" ]; then       # computed on the PBS cluster by the queue (absent for RunPod results)
    left=$(find "$Q/todo" "$Q/claimed" "$Q/failed" -name '*.task' 2>/dev/null | wc -l)
    echo "=== delta1 queue: done $(ls "$Q/done" 2>/dev/null | wc -l), not done $left"
  fi
  if ! "$RSCRIPT" R/pca24_check_delta1.R --d1 "$D1" --out "$OUT/check_delta1.txt"; then
    echo "Not every text is recomputed (see above; on the PBS cluster: bash $PCA24/submit_delta1.sh status / requeue / submit)."
    echo "PCA of delta1_* not run."
    exit 1
  fi
fi

"$RSCRIPT" R/pca24_run.R --sources "$SOURCES" --cores "$NC" --out "$OUT"
st=$?
echo "=== done $(date)  exit $st"
exit $st
