#!/bin/bash
# Build runpod_delta1.tgz (code + seven corpora + runbook) from the repository.
# Run from anywhere; the repository is found from this script's location.
# block_order_pll.py is taken from order-intervention/ and patched in the copy
# (pca24/blkord_perms.patch) if the repository file is not patched yet.
#
#   bash pca24/runpod/make_bundle.sh [OUTDIR]
#     -> OUTDIR/runpod_delta1.tgz, OUTDIR/send_delta1.sh (WSL2; checks the tgz md5),
#        OUTDIR/pod_setup_delta1.sh (pod)
set -eu
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PCA24="$(dirname "$HERE")"; REPO="$(dirname "$PCA24")"; OI="$REPO/order-intervention"
OUT="${1:-$PWD}"; T="$(mktemp -d)"; B="$T/runpod_delta1"
mkdir -p "$B/texts"
cp "$OI"/{block_order_pll.py,pll_sigma.py,aoar_core.py,order_intervention.py,block_order_selftest.py} "$B/"
case "$(md5sum "$B/block_order_pll.py" | cut -d' ' -f1)" in
  5d2ac5337e19c2ed065e9cf3ceb52988) patch -s -p2 -d "$B" < "$PCA24/blkord_perms.patch" ;;
  0db9277438580cd2dac79f11bffff9d2) ;;
  *) echo "unexpected block_order_pll.py version"; exit 1 ;;
esac
[ "$(md5sum "$B/block_order_pll.py" | cut -d' ' -f1)" = 0db9277438580cd2dac79f11bffff9d2 ] || { echo "patch failed"; exit 1; }
for c in Opus46 GPT54 GPT56 Gemini31 Fable5; do cp "$OI/fixed_text_$c.json" "$B/texts/"; done
cp "$REPO/correction/data/inputs/fixed_text_graphcorpus.json" "$REPO/correction/data/inputs/fixed_text_graphcorpus_gpt.json" "$B/texts/"
cp "$HERE"/{rented_run_delta1.sh,start_delta1.sh,status_delta1.sh,README_runpod.txt} "$B/"
chmod +x "$B"/*.sh
(cd "$B" && find . -type f ! -name MD5SUMS.txt | sed 's|^\./||' | sort | xargs md5sum > MD5SUMS.txt)
tar czf "$OUT/runpod_delta1.tgz" -C "$T" runpod_delta1
rm -rf "$T"
M=$(md5sum "$OUT/runpod_delta1.tgz" | cut -d' ' -f1)
sed "s/@WANT_MD5@/$M/" "$HERE/send_delta1.sh.in" > "$OUT/send_delta1.sh"     # local WSL2 side
cp "$HERE/pod_setup_delta1.sh" "$OUT/"                                        # pod side
echo "$OUT/runpod_delta1.tgz  $M"
echo "$OUT/send_delta1.sh  $OUT/pod_setup_delta1.sh"
