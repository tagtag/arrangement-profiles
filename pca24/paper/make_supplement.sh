#!/usr/bin/env bash
# =============================================================================
# make_supplement.sh -- the anonymous supplementary material for double-blind
# review: one ZIP file, made from the last commit and checked
#
#   bash pca24/paper/make_supplement.sh OUTDIR     OUTDIR outside the repository; needs git, zip and
#                                                  Rscript (with jsonlite); latexmk for check 7
#   bash pca24/paper/make_supplement.sh --selftest
#
# Writes OUTDIR/supplementary_material.zip and, beside it, OUTDIR/supplementary_material.txt
# (the commit, the size and md5 of the ZIP, and what was left out or moved).  The .txt is
# not put in the ZIP: the commit would point to the repository.
#
# The ZIP holds one folder, supplementary_material/, with
#   README.md          paper/README_supplement.md
#   pca24/             every file that git tracks under pca24/ at HEAD, except the files of
#                      DROP below and the PDF figures under out/ (not in the paper; size);
#                      the LaTeX sources and refs.bib without their comments ('%' kept)
#   correction/ ...    the inputs outside pca24/ that the records out/STAMPS/*.tsv list
#   anonymized_logs/   the files under pca24/out/ that print the paths of the machine,
#                      under the same paths, with the repository -> <repo> and $HOME -> ~
# Nothing is written if a check fails:
#   1 nothing under pca24/ differs from HEAD; every recorded input outside pca24/ exists
#   2 every file that a record lists is in the copy, except the PDFs and the moved logs
#   3 no string that could name the authors or the machine is left, in the contents
#     (also inside .gz files) or in the file names: FORBIDDEN_CS, FORBIDDEN_CI, the word
#     ICR, Japanese characters, and "taguchi" except in the citation of the earlier paper
#   4 Rscript paper/check_fresh.R in the copy: no step STALE or NO STAMP
#   5 Rscript paper/make_numbers.R in the copy writes numbers.tex as committed except its
#     status line, which says "unchecked here", and numbers_values.tsv and claims_fp.tsv
#     as committed (paper/README_supplement.md says so)
#   6 the self-tests of the scripts in the copy pass
#   7 main_tmlr.tex without comments typesets to the same PDF as with them, where latexmk is
#     installed; where it is not, check 7 is skipped and the .txt lists the md5 of the LaTeX
#     sources without comments, to compare with a copy typeset on another machine
#   8 the ZIP is at most LIMIT bytes (100 MB: the limit of TMLR for supplementary material)
# MAKE_SUPPLEMENT_SKIP_RUNS=1 skips checks 4-7 (only the self-test uses it; the .txt says so).
# =============================================================================
set -Eeuo pipefail
trap 'echo "STOPPED: unexpected failure at line $LINENO of make_supplement.sh" >&2' ERR

NAME=supplementary_material
LIMIT=${MAKE_SUPPLEMENT_LIMIT:-100000000}
# relative to pca24/: the files that name the authors, the working files in Japanese and the
# files that only the checks of the paper sources use, the instructions for RunPod in Japanese,
# the helper for the online editor, this script, and its README (which becomes README.md)
DROP=(paper/main.tex paper/sec_backmatter.tex paper/build_info.tex
      paper/outline.md paper/outline_values.md paper/glossary.md paper/revisions.md
      paper/check_paper.R paper/check_terms.R paper/check_glossary.R paper/paper_lib.R
      paper/allowed_numbers.tsv paper/stamp.R paper/build.R
      runpod/README_runpod.txt arlogp/README_runpod.txt sigblk/README_runpod.txt
      paper/sync_overleaf.sh paper/make_supplement.sh paper/README_supplement.md)
STRIP_TEX_GLOB='paper/main_tmlr.tex paper/sec_*.tex'      # comments removed, '%' kept
STRIP_BIB=paper/refs.bib                                   # comment lines removed
# strings that must not be left (CS: as written; CI: in any case)
FORBIDDEN_CS=(tagtag granular 0000-0003-0867 /scl9/ /user1/ /tag/ tag@ arrangement-profiles LLM_paper_2 田口 化研)
FORBIDDEN_CI=(turki chuo kyoto abdulaziz jeddah overleaf)

die() { echo "STOPPED: $*" >&2; exit 1; }

# ------------------------------------------------------------------ pieces --
strip_tex() { sed -E -i 's/(^|[^\\])%.*$/\1%/' "$1"; }
strip_bib() { sed -i '/^[[:space:]]*%/d' "$1"; }

# the lines (file:line:text) that hold a forbidden string, below folder $1 (scratch in $2)
scan() {
  local d=$1 t=$2
  printf '%s\n' "${FORBIDDEN_CS[@]}" > "$t/cs.txt"; printf '%s\n' "${FORBIDDEN_CI[@]}" > "$t/ci.txt"
  scan_text() {   # $1 = label for the file, stdin = its text
    local f=$1; tee "$t/one.txt" > /dev/null
    { LC_ALL=C grep -n -F -f "$t/cs.txt" "$t/one.txt" || true
      LC_ALL=C grep -n -i -F -f "$t/ci.txt" "$t/one.txt" || true
      LC_ALL=C grep -n -w ICR "$t/one.txt" || true
      LC_ALL=C grep -n -E $'[\xe3-\xe9][\x80-\xbf][\x80-\xbf]' "$t/one.txt" | sed 's/$/   <- Japanese characters/' || true
      LC_ALL=C grep -n -i taguchi "$t/one.txt" \
        | sed -E 's/taguchi2026//g; s/author[[:space:]]*=[[:space:]]*\{Taguchi, Y\.-\{H\}\.\}//; s/^([0-9]+:)[0-9]+\. Y\.-H\. Taguchi, /\1/' \
        | LC_ALL=C grep -i taguchi || true
    } | sed "s#^#$f:#"
  }
  ( cd "$d"
    find . -type f -print0 | while IFS= read -r -d '' f; do
      case "$f" in
        *.gz) if zcat -t "$f" 2> /dev/null; then zcat "$f" | scan_text "$f"; else echo "$f: not a readable gzip file"; fi ;;
        *) if LC_ALL=C grep -q -I '' "$f" 2>/dev/null || [ ! -s "$f" ]; then scan_text "$f" < "$f"
           else LC_ALL=C tr -c '[:print:]\n' '\n' < "$f" | scan_text "$f (binary)"; fi ;;
      esac
    done
    find . | scan_text "(file names)"
  )
}

# ------------------------------------------------------------------- build --
build() {
  local OUTDIR=$1
  local HERE TOP PCA S OUT
  HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P); PCA=$(dirname "$HERE"); TOP=$(dirname "$PCA")
  [ "$(git -C "$TOP" rev-parse --show-toplevel 2>/dev/null)" = "$TOP" ] || die "$TOP is not the top of a git repository"
  mkdir -p "$OUTDIR"; OUT=$(cd "$OUTDIR" && pwd -P)
  case "$OUT/" in "$TOP"/*) die "OUTDIR ($OUT) is inside the repository";; esac
  [ -z "$(git -C "$TOP" status --porcelain -- pca24)" ] || { git -C "$TOP" status --short -- pca24 | head; die "pca24/ differs from HEAD (check 1)"; }
  local skip=${MAKE_SUPPLEMENT_SKIP_RUNS:-0}
  if [ "$skip" != 1 ]; then command -v Rscript > /dev/null || die "Rscript not found"; fi
  command -v zip > /dev/null || die "zip not found"
  W=$(mktemp -d); trap 'rm -rf "$W"' EXIT      # W is global: the trap runs after build returns
  S="$W/$NAME"; mkdir -p "$S"
  local commit; commit=$(git -C "$TOP" rev-parse HEAD)
  echo "== copy of pca24/ at $(git -C "$TOP" rev-parse --short=7 HEAD)"
  git -C "$TOP" archive --format=tar HEAD pca24 | tar -x -C "$S"
  \cp -f "$S/pca24/paper/README_supplement.md" "$S/README.md"
  local dropped=() f
  for f in "${DROP[@]}"; do if [ -e "$S/pca24/$f" ]; then rm -f "$S/pca24/$f"; dropped+=("$f"); fi; done
  ( cd "$S" && find pca24/out -type f -name '*.pdf' | sort ) > "$W/pdfs.txt"
  ( cd "$S" && xargs -r rm -f < "$W/pdfs.txt" )
  echo "   left out: ${#dropped[@]} files of DROP, $(wc -l < "$W/pdfs.txt") PDFs under out/"
  # the logs that print the paths of the machine
  ( cd "$S" && { LC_ALL=C grep -r -l -I -F -e /user1/ -e /scl9/ -e "$TOP" -e "$HOME/" pca24/out || true; } | sort ) > "$W/moved.txt"
  local home_p; home_p=$(cd "$HOME" && pwd -P)
  while IFS= read -r f; do
    mkdir -p "$S/anonymized_logs/$(dirname "$f")"
    sed -e "s#$TOP#<repo>#g" -e "s#$home_p#~#g" -e "s#$HOME#~#g" "$S/$f" > "$S/anonymized_logs/$f"
    rm -f "$S/$f"
  done < "$W/moved.txt"
  echo "   moved to anonymized_logs/: $(wc -l < "$W/moved.txt") files"
  ( cd "$S/pca24" && for g in $STRIP_TEX_GLOB; do if [ -f "$g" ]; then strip_tex "$g"; fi; done )
  if [ -f "$S/pca24/$STRIP_BIB" ]; then strip_bib "$S/pca24/$STRIP_BIB"; fi
  ( cd "$S/pca24" && for g in $STRIP_TEX_GLOB $STRIP_BIB; do if [ -f "$g" ]; then md5sum "$g"; fi; done ) > "$W/stripped_md5.txt"
  # the inputs outside pca24/ that the records list
  local rec="$W/records.tsv"
  cat "$S"/pca24/out/STAMPS/*.tsv | awk -F'\t' '$1 ~ /^(script|input|output)$/ {print $1"\t"$2}' | sort -u > "$rec"
  local n=0
  while IFS= read -r f; do
    [ -f "$TOP/$f" ] || die "recorded input not found: $f (check 1)"
    mkdir -p "$S/$(dirname "$f")"; cp -p "$TOP/$f" "$S/$f"; n=$((n + 1))
  done < <(awk -F'\t' '$1 == "input" && $2 !~ /^pca24\// {print $2}' "$rec")
  echo "   copied: $n recorded inputs outside pca24/"
  # check 2
  cut -f2 "$rec" | sort -u | while IFS= read -r f; do [ -e "$S/$f" ] || echo "$f"; done > "$W/absent.txt"
  sort -u "$W/pdfs.txt" "$W/moved.txt" > "$W/expected_absent.txt"
  comm -23 "$W/absent.txt" "$W/expected_absent.txt" > "$W/bad_absent.txt"
  [ ! -s "$W/bad_absent.txt" ] || { head "$W/bad_absent.txt"; die "recorded files missing from the copy (check 2)"; }
  echo "== check 2: every recorded file is in the copy, except $(wc -l < "$W/absent.txt") files: the PDFs and the moved logs"
  # check 3
  mkdir -p "$W/scan"; scan "$S" "$W/scan" > "$W/hits.txt"
  [ ! -s "$W/hits.txt" ] || { head -20 "$W/hits.txt"; die "$(wc -l < "$W/hits.txt") line(s) that could name the authors (check 3)"; }
  echo "== check 3: no string that could name the authors or the machine"
  local fresh="skipped" numbers="skipped" selftests="skipped" tex="skipped"
  if [ "$skip" = 1 ]; then
    echo "WARNING: checks 4-7 skipped (MAKE_SUPPLEMENT_SKIP_RUNS=1)"
  else
    # check 4
    ( cd "$S/pca24" && Rscript paper/check_fresh.R ) > "$W/fresh.txt" 2>&1 || { tail -20 "$W/fresh.txt"; die "check_fresh.R in the copy: a step is STALE or has NO STAMP (check 4)"; }
    fresh="$(grep -c -E '^[A-Za-z0-9_]+ +FRESH$' "$W/fresh.txt" || true) steps FRESH, $(grep -c -E '^[A-Za-z0-9_]+ +UNCHECKED$' "$W/fresh.txt" || true) UNCHECKED"
    echo "== check 4: check_fresh.R: $fresh"
    # check 5
    cp -a "$S" "$W/num"
    ( cd "$W/num/pca24" && Rscript paper/make_numbers.R ) > "$W/num.txt" 2>&1 || { tail -20 "$W/num.txt"; die "make_numbers.R in the copy failed (check 5)"; }
    diff <(grep -v 'numbersstatus' "$S/pca24/paper/numbers.tex") <(grep -v 'numbersstatus' "$W/num/pca24/paper/numbers.tex") > /dev/null \
      || die "make_numbers.R in the copy wrote another numbers.tex (check 5)"
    grep 'numbersstatus' "$W/num/pca24/paper/numbers.tex" | grep -q '{unchecked here}' \
      || die "the status line of the rewritten numbers.tex does not say 'unchecked here' (check 5)"
    for f in numbers_values.tsv claims_fp.tsv; do cmp -s "$S/pca24/paper/$f" "$W/num/pca24/paper/$f" || die "make_numbers.R in the copy wrote another $f (check 5)"; done
    numbers="numbers.tex as committed except the status line ('unchecked here')"
    echo "== check 5: make_numbers.R: $numbers"
    # check 6
    cp -a "$S" "$W/st"; local nt=0
    for f in "$W"/st/pca24/R/*.R "$W"/st/pca24/paper/*.R; do
      grep -q -- --selftest "$f" || continue
      ( cd "$W/st/pca24" && Rscript "$f" --selftest ) > "$W/st.txt" 2>&1 || { tail -20 "$W/st.txt"; die "self-test of $(basename "$f") failed in the copy (check 6)"; }
      nt=$((nt + 1))
    done
    selftests="$nt self-tests passed"
    echo "== check 6: $selftests"
    # check 7
    if ! command -v latexmk > /dev/null; then
      tex="skipped: latexmk is not installed here (the md5 of the sources without comments are listed below)"
    else
    mkdir -p "$W/tex_a" "$W/tex_b"
    git -C "$TOP" archive --format=tar HEAD pca24/paper | tar -x -C "$W/tex_a"
    cp -a "$S/pca24/paper/." "$W/tex_b/"
    local ep; ep=$(git -C "$TOP" log -1 --format=%ct)
    for d in "$W/tex_a/pca24/paper" "$W/tex_b"; do
      ( cd "$d" && SOURCE_DATE_EPOCH=$ep FORCE_SOURCE_DATE=1 latexmk -pdf -interaction=nonstopmode -halt-on-error -outdir=tbuild main_tmlr.tex ) > "$W/tex.txt" 2>&1 \
        || { tail -20 "$W/tex.txt"; die "main_tmlr.tex did not typeset in $d (check 7)"; }
    done
    local pa="$W/tex_a/pca24/paper/tbuild/main_tmlr.pdf" pb="$W/tex_b/tbuild/main_tmlr.pdf"
    pdf_norm() { LC_ALL=C sed -E 's#/(CreationDate|ModDate) *\([^)]*\)##g; s#/ID *\[ *<[0-9A-Fa-f]+> *<[0-9A-Fa-f]+> *\]##g' "$1"; }
    if cmp -s "$pa" "$pb"; then tex="the same PDF, byte for byte"
    elif cmp -s <(pdf_norm "$pa") <(pdf_norm "$pb"); then tex="the same PDF apart from its dates and ID"
    else
      command -v pdftotext > /dev/null || die "the two PDFs differ and pdftotext is not installed to compare their text (check 7)"
      pdftotext "$pa" "$W/a.txt"; pdftotext "$pb" "$W/b.txt"
      cmp -s "$W/a.txt" "$W/b.txt" || die "main_tmlr.tex without comments gives another text (check 7)"
      tex="the same text (pdftotext)"
    fi
    fi
    echo "== check 7: main_tmlr.tex with and without comments: $tex"
  fi
  # check 8
  rm -f "$OUT/$NAME.zip.part"
  ( cd "$W" && zip -q -r -9 -X "$OUT/$NAME.zip.part" "$NAME" )
  local size; size=$(stat -c %s "$OUT/$NAME.zip.part")
  if [ "$size" -gt "$LIMIT" ]; then rm -f "$OUT/$NAME.zip.part"; die "the ZIP has $size bytes, more than $LIMIT (check 8)"; fi
  mv -f "$OUT/$NAME.zip.part" "$OUT/$NAME.zip"
  local md5; md5=$(md5sum < "$OUT/$NAME.zip" | cut -d' ' -f1)
  {
    echo "supplementary material for double-blind review, made by pca24/paper/make_supplement.sh"
    echo "commit     $commit"
    echo "date       $(date '+%Y-%m-%d %H:%M:%S %Z')"
    echo "zip        $NAME.zip, $size bytes (limit $LIMIT), md5 $md5, $(find "$S" -type f | wc -l) files"
    echo "check 4    $fresh"
    echo "check 5    $numbers"
    echo "check 6    $selftests"
    echo "check 7    $tex"
    echo "left out (DROP):"; printf '  pca24/%s\n' "${dropped[@]}"
    echo "left out (PDF figures):"; sed 's/^/  /' "$W/pdfs.txt"
    echo "moved to anonymized_logs/ (paths replaced):"; sed 's/^/  /' "$W/moved.txt"
    echo "LaTeX sources and refs.bib without comments (md5):"; sed 's/^/  /' "$W/stripped_md5.txt"
  } > "$OUT/$NAME.txt"
  echo "== check 8: $(awk -v s="$size" 'BEGIN{printf "%.1f MB", s/1e6}') (limit $(awk -v s="$LIMIT" 'BEGIN{printf "%.0f MB", s/1e6}'))"
  echo "== written: $OUT/$NAME.zip (md5 $md5) and $OUT/$NAME.txt"
}

# ---------------------------------------------------------------- selftest --
selftest() {
  local me T ok=0 bad=0
  for c in git zip unzip gzip; do command -v "$c" > /dev/null || { echo "selftest needs $c"; return 1; }; done
  me=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/$(basename "${BASH_SOURCE[0]}")
  T=$(mktemp -d); trap 'rm -rf "$T"' RETURN
  export HOME="$T/home"; mkdir -p "$HOME"
  local R="$HOME/repo"
  mk_repo() {
    rm -rf "$R"; mkdir -p "$R/pca24/paper" "$R/pca24/out/STAMPS" "$R/pca24/out/s1" "$R/pca24/runpod" "$R/correction/data"
    cp "$me" "$R/pca24/paper/make_supplement.sh"
    printf '# Supplementary material\nSee Ref. [2].\n2. Y.-H. Taguchi, arXiv:2611.23049, version 4 (2026).\n' > "$R/pca24/paper/README_supplement.md"
    printf '\\author{Y.-H. Taguchi and Turki Turki}\n' > "$R/pca24/paper/main.tex"
    printf '%% main_tmlr.tex -- 1 序論\n\\title{T} %% note\nFifty\\%% of the texts\\citep{taguchi2026}. %% Kyoto\n' > "$R/pca24/paper/main_tmlr.tex"
    printf '%% copied from the earlier paper of Turki\n@misc{taguchi2026,\n  author       = {Taguchi, Y.-{H}.},\n  url = {a%%20b}}\n' > "$R/pca24/paper/refs.bib"
    printf 'メモ\n' > "$R/pca24/paper/outline.md"
    printf 'GPU の手順\n' > "$R/pca24/runpod/README_runpod.txt"
    printf 'a\tb\n1\t2\n' > "$R/pca24/out/s1/t.tsv"
    printf '%%PDF-1.4 fake\n' > "$R/pca24/out/s1/fig.pdf"
    printf 'read %s/pca24/out/s1/t.tsv and %s/data/x\n' "$R" "$HOME" > "$R/pca24/out/s1/log.txt"
    printf '{"x": 1}\n' > "$R/correction/data/x.json"
    printf 'v\n' | gzip > "$R/pca24/out/s1/v.tsv.gz"
    printf '#step\ts1\nkind\tpath\tmd5\nscript\tpca24/paper/main_tmlr.tex\tx\ninput\tcorrection/data/x.json\tx\noutput\tpca24/out/s1/t.tsv\tx\noutput\tpca24/out/s1/fig.pdf\tx\noutput\tpca24/out/s1/log.txt\tx\noutput\tpca24/out/s1/v.tsv.gz\tx\n' > "$R/pca24/out/STAMPS/s1.tsv"
    ( cd "$R" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -q -m t )
  }
  commit_all() { ( cd "$R" && git add -A && git -c user.email=t@t -c user.name=t commit -q -m t2 ); }
  run() { MAKE_SUPPLEMENT_SKIP_RUNS=1 bash "$R/pca24/paper/make_supplement.sh" "$@" > "$T/out.txt" 2>&1; }
  t() { if "$2"; then ok=$((ok + 1)); else echo "FAIL: $1"; tail -5 "$T/out.txt"; bad=$((bad + 1)); fi; }
  # the good case
  good() {
    mk_repo; run "$T/o" || return 1
    local Z="$T/z"; rm -rf "$Z"; mkdir -p "$Z"; (cd "$Z" && unzip -q "$T/o/$NAME.zip") || return 1
    local s="$Z/$NAME"
    [ -f "$s/README.md" ] && [ ! -e "$s/pca24/paper/main.tex" ] && [ ! -e "$s/pca24/paper/outline.md" ] &&
    [ ! -e "$s/pca24/paper/make_supplement.sh" ] && [ ! -e "$s/pca24/paper/README_supplement.md" ] &&
    [ ! -e "$s/pca24/runpod/README_runpod.txt" ] && [ ! -e "$s/pca24/out/s1/fig.pdf" ] &&
    [ ! -e "$s/pca24/out/s1/log.txt" ] && [ -f "$s/correction/data/x.json" ] && [ -f "$s/pca24/out/s1/t.tsv" ] &&
    grep -q '^read <repo>/pca24/out/s1/t.tsv and ~/data/x$' "$s/anonymized_logs/pca24/out/s1/log.txt" &&
    [ "$(sed -n 1p "$s/pca24/paper/main_tmlr.tex")" = "%" ] && [ "$(sed -n 2p "$s/pca24/paper/main_tmlr.tex")" = '\title{T} %' ] &&
    [ "$(sed -n 3p "$s/pca24/paper/main_tmlr.tex")" = 'Fifty\% of the texts\citep{taguchi2026}. %' ] &&
    ! grep -q '^%' "$s/pca24/paper/refs.bib" && grep -q 'a%20b' "$s/pca24/paper/refs.bib" &&
    grep -q 'checks 4-7 skipped\|skipped' "$T/o/$NAME.txt"
  }
  t "the ZIP holds what it should" good
  dirty() { mk_repo; echo x >> "$R/pca24/out/s1/t.tsv"; ! run "$T/o" && grep -q 'differs from HEAD' "$T/out.txt"; }
  t "a change not committed stops it" dirty
  name() { mk_repo; printf 'thanks to Turki\n' >> "$R/pca24/out/s1/t.tsv"; commit_all; ! run "$T/o" && grep -q 'check 3' "$T/out.txt"; }
  t "a name in a kept file stops it" name
  tag() { mk_repo; printf 'Taguchi said\n' >> "$R/pca24/out/s1/t.tsv"; commit_all; ! run "$T/o" && grep -q 'Taguchi said' "$T/out.txt"; }
  t "'Taguchi' outside the citation stops it" tag
  gz() { mk_repo; printf 'kyoto\n' | gzip > "$R/pca24/out/s1/v.tsv.gz"; commit_all; ! run "$T/o" && grep -q 'v.tsv.gz' "$T/out.txt"; }
  t "a name inside a .gz file stops it" gz
  ja() { mk_repo; printf '注\n' >> "$R/pca24/out/s1/t.tsv"; commit_all; ! run "$T/o" && grep -q 'Japanese' "$T/out.txt"; }
  t "Japanese characters in a kept file stop it" ja
  icr() { mk_repo; printf 'run on ICR\n' >> "$R/pca24/out/s1/t.tsv"; commit_all; ! run "$T/o" && grep -q 'check 3' "$T/out.txt"; }
  t "the word ICR stops it" icr
  fname() { mk_repo; printf 'x\n' > "$R/pca24/out/s1/kyoto.tsv"; commit_all; ! run "$T/o" && grep -q 'file names' "$T/out.txt"; }
  t "a name in a file name stops it" fname
  absent() { mk_repo; printf 'output\tpca24/out/s1/gone.tsv\tx\n' >> "$R/pca24/out/STAMPS/s1.tsv"; commit_all; ! run "$T/o" && grep -q 'check 2' "$T/out.txt"; }
  t "a recorded file missing from the copy stops it" absent
  noinput() { mk_repo; printf 'input\tcorrection/data/none.json\tx\n' >> "$R/pca24/out/STAMPS/s1.tsv"; commit_all; ! run "$T/o" && grep -q 'recorded input not found' "$T/out.txt"; }
  t "a recorded input outside pca24/ that is not there stops it" noinput
  inside() { mk_repo; ! run "$R/zips" && grep -q 'inside the repository' "$T/out.txt"; }
  t "OUTDIR inside the repository stops it" inside
  big() { mk_repo; ! MAKE_SUPPLEMENT_LIMIT=100 run "$T/o2" && grep -q 'check 8' "$T/out.txt" && [ ! -e "$T/o2/$NAME.zip" ] && [ ! -e "$T/o2/$NAME.zip.part" ]; }
  t "a ZIP over the limit stops it and is removed" big
  echo "selftest: $ok passed, $bad failed"
  [ "$bad" = 0 ] && echo "selftest OK"
}

case "${1:-}" in
  --selftest) selftest ;;
  ""|-h|--help) sed -n '2,8p' "$0"; exit 1 ;;
  *) build "$1" ;;
esac
