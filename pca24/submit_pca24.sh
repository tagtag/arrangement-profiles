#!/bin/bash
# Submit the PCA of every source in sources.tsv whose input files exist
# (one SMALL job, 12 cores).  Sources still being computed are SKIPPED and can
# be added later by running this again (or by the final job of submit_delta1.sh).
#
#   bash pca24/submit_pca24.sh            all sources
#   SOURCES='sigma_*' bash pca24/submit_pca24.sh
set -u
PCA24="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$PCA24/.." && pwd)"
: "${SOURCES:=all}"; : "${OUT:=$PCA24/out}"
: "${RSCRIPT:=$HOME/miniconda3/envs/r_env/bin/Rscript}"
: "${QSUB:=qsub}"
mkdir -p "$OUT/logs"
id=$($QSUB -N pca24 -o "$OUT/logs/" \
        -v "REPO=$REPO,PCA24=$PCA24,SOURCES=$SOURCES,OUT=$OUT,RSCRIPT=$RSCRIPT" \
        "$PCA24/pbs/pca24_job.sh") || exit 1
echo "submitted $id  (log in $OUT/logs/, results in $OUT/<source>/)"
