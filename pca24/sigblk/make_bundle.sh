#!/bin/bash
# Build runpod_sigblk.tgz (code + seven corpora + runbook) from the repository.
# block_sigma_fb.py is taken from order-intervention/ and patched in the copy
# with pca24/sigblk/sigfb_tokens.patch (the repository file itself is not changed).
#
#   bash pca24/sigblk/make_bundle.sh [OUTDIR]
#     -> OUTDIR/runpod_sigblk.tgz, OUTDIR/send_sigblk.sh (WSL2; checks the tgz md5),
#        OUTDIR/pod_setup_sigblk.sh (pod)
set -eu
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PCA24="$(dirname "$HERE")"; REPO="$(dirname "$PCA24")"; OI="$REPO/order-intervention"
OUT="${1:-$PWD}"; T="$(mktemp -d)"; B="$T/runpod_sigblk"
mkdir -p "$B/texts"
cp "$OI"/{block_sigma_fb.py,block_sigma_fb_selftest.py,aoar_core.py,order_intervention.py,block_order_pll.py,pll_sigma.py} "$B/"
[ "$(md5sum "$B/block_sigma_fb.py" | cut -d' ' -f1)" = ee89102e49566a576fbe4cb5398e4234 ] || { echo "unexpected block_sigma_fb.py version"; exit 1; }
patch -s -p2 -d "$B" < "$HERE/sigfb_tokens.patch"
[ "$(md5sum "$B/block_sigma_fb.py" | cut -d' ' -f1)" = ccc3a3f14f0ab7295bff26ea3c91d5b5 ] || { echo "patch failed"; exit 1; }
for c in Opus46 GPT54 GPT56 Gemini31 Fable5; do cp "$OI/fixed_text_$c.json" "$B/texts/"; done
cp "$REPO/correction/data/inputs/fixed_text_graphcorpus.json" "$REPO/correction/data/inputs/fixed_text_graphcorpus_gpt.json" "$B/texts/"
cp "$HERE"/{rented_run_sigblk.sh,start_sigblk.sh,status_sigblk.sh,README_runpod.txt} "$B/"
chmod +x "$B"/*.sh
(cd "$B" && find . -type f ! -name MD5SUMS.txt | sed 's|^\./||' | sort | xargs md5sum > MD5SUMS.txt)
tar czf "$OUT/runpod_sigblk.tgz" -C "$T" runpod_sigblk
rm -rf "$T"
M=$(md5sum "$OUT/runpod_sigblk.tgz" | cut -d' ' -f1)
sed "s/@WANT_MD5@/$M/" "$HERE/send_sigblk.sh.in" > "$OUT/send_sigblk.sh"     # local WSL2 side
cp "$HERE/pod_setup_sigblk.sh" "$OUT/"                                        # pod side
echo "$OUT/runpod_sigblk.tgz  $M"
echo "$OUT/send_sigblk.sh  $OUT/pod_setup_sigblk.sh"
