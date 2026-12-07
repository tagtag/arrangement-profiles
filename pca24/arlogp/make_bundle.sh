#!/bin/bash
# Build runpod_arlogp.tgz (code + seven corpora + runbook) from the repository.
# block_order_pll.py is taken from order-intervention/ and patched in the copy with
# pca24/blkord_perms.patch (stores Delta per arrangement, as the delta1 rerun) and
# pca24/arlogp/blkord_logp.patch (also stores log P per arrangement).  The repository
# file itself is not changed.
#
#   bash pca24/arlogp/make_bundle.sh [OUTDIR]
#     -> OUTDIR/runpod_arlogp.tgz, OUTDIR/send_arlogp.sh (WSL2; checks the tgz md5),
#        OUTDIR/pod_setup_arlogp.sh (pod)
set -eu
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PCA24="$(dirname "$HERE")"; REPO="$(dirname "$PCA24")"; OI="$REPO/order-intervention"
OUT="${1:-$PWD}"; T="$(mktemp -d)"; B="$T/runpod_arlogp"
mkdir -p "$B/texts"
cp "$OI"/{block_order_pll.py,pll_sigma.py,aoar_core.py,order_intervention.py,block_order_selftest.py} "$B/"
m() { md5sum "$B/block_order_pll.py" | cut -d' ' -f1; }
[ "$(m)" = 5d2ac5337e19c2ed065e9cf3ceb52988 ] || { echo "unexpected block_order_pll.py version"; exit 1; }
patch -s -p2 -d "$B" < "$PCA24/blkord_perms.patch"
[ "$(m)" = 0db9277438580cd2dac79f11bffff9d2 ] || { echo "blkord_perms.patch failed"; exit 1; }
patch -s -p2 -d "$B" < "$HERE/blkord_logp.patch"
[ "$(m)" = 1b99ab97919b36b84a4cf3ea3a1aecd5 ] || { echo "blkord_logp.patch failed"; exit 1; }
for c in Opus46 GPT54 GPT56 Gemini31 Fable5; do cp "$OI/fixed_text_$c.json" "$B/texts/"; done
cp "$REPO/correction/data/inputs/fixed_text_graphcorpus.json" "$REPO/correction/data/inputs/fixed_text_graphcorpus_gpt.json" "$B/texts/"
cp "$HERE"/{rented_run_arlogp.sh,start_arlogp.sh,status_arlogp.sh,README_runpod.txt} "$B/"
chmod +x "$B"/*.sh
(cd "$B" && find . -type f ! -name MD5SUMS.txt | sed 's|^\./||' | sort | xargs md5sum > MD5SUMS.txt)
tar czf "$OUT/runpod_arlogp.tgz" -C "$T" runpod_arlogp
rm -rf "$T"
M=$(md5sum "$OUT/runpod_arlogp.tgz" | cut -d' ' -f1)
sed "s/@WANT_MD5@/$M/" "$HERE/send_arlogp.sh.in" > "$OUT/send_arlogp.sh"     # local WSL2 side
cp "$HERE/pod_setup_arlogp.sh" "$OUT/"                                        # pod side
echo "$OUT/runpod_arlogp.tgz  $M"
echo "$OUT/send_arlogp.sh  $OUT/pod_setup_arlogp.sh"
