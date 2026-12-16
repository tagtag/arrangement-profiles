#!/usr/bin/env bash
# =============================================================================
# sync_overleaf.sh -- exchange the LaTeX files of pca24/paper with the Overleaf project,
# through the GitHub repository that Overleaf's GitHub synchronization uses
# (tagtag/LLM_paper_2).  Overleaf does not sync by itself:
#   after a send:     in Overleaf, Integrations > GitHub > pull the changes from GitHub
#   before a fetch:   in Overleaf, Integrations > GitHub > Push Overleaf changes to GitHub
#
#   bash paper/sync_overleaf.sh status          what differs between pca24/paper and GitHub
#   bash paper/sync_overleaf.sh send [--first]  numbers and checks (paper/build.R), copy the
#                                               LaTeX files into the clone, commit
#                                               "pca24 <commit>: <subject>", push
#   bash paper/sync_overleaf.sh fetch           Overleaf's edits since the last send, as a patch
#                                               for pca24/paper (/tmp/overleaf_edits.patch)
#
# Files exchanged: main.tex, main_tmlr.tex, main_neuro.tex, sec_*.tex, refs.bib, tmlr.sty, tmlr.bst, elsarticle.cls, elsarticle-harv.bst, fig/ (written in pca24/paper or in Overleaf),
# and numbers.tex, build_info.tex (generated here; an edit to them in Overleaf stops the script).
# The repository is the master copy: Overleaf's edits come back only through fetch, a patch
# that is applied, checked (paper/check_paper.R) and committed in pca24/paper.
#
# send stops when: pca24/paper has uncommitted changes; the numbers or the tables are not
# fresh (paper/make_numbers.R --check); GitHub has Overleaf edits that pca24/paper does not
# have yet (run fetch first); the clone has local changes.  The first send needs --first
# (it replaces the files of Overleaf's initial import).
#
# The clone is outside this repository: $OVERLEAF_DIR (default ~/LLM2/LLM_paper_2), made once
#   git clone https://github.com/tagtag/LLM_paper_2.git ~/LLM2/LLM_paper_2
# =============================================================================
set -euo pipefail
PAPER="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PCA24="$(dirname "$PAPER")"
OVL="${OVERLEAF_DIR:-$HOME/LLM2/LLM_paper_2}"
PATCH="${OVERLEAF_PATCH:-/tmp/overleaf_edits.patch}"
WRITTEN=(main.tex main_tmlr.tex main_neuro.tex 'sec_*.tex' refs.bib fig tmlr.sty tmlr.bst elsarticle.cls elsarticle-harv.bst)   # pathspecs of the files written by people (tmlr.sty and tmlr.bst: the TMLR style; elsarticle.cls and elsarticle-harv.bst: the Elsevier class; neither modified)
GENERATED=(numbers.tex build_info.tex)               # written by paper/make_numbers.R and paper/build.R

die() { echo "STOPPED: $*" >&2; exit 1; }
[ -d "$OVL/.git" ] || die "no clone at $OVL  (git clone https://github.com/tagtag/LLM_paper_2.git $OVL)"
git -C "$OVL" fetch -q origin
BR=$(git -C "$OVL" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||' || true); BR=${BR:-main}
REMOTE="origin/$BR"

# the exchanged files present in a directory (relative names)
files_in() { (cd "$1" && { ls main.tex main_tmlr.tex main_neuro.tex sec_*.tex refs.bib tmlr.sty tmlr.bst elsarticle.cls elsarticle-harv.bst numbers.tex build_info.tex 2>/dev/null || true; [ -d fig ] && find fig -type f; true; } | sort -u); }
# the last commit made by a send
last_send() { git -C "$OVL" log --format=%H -E --grep='^pca24 [0-9a-f]{7,}' -1 "$REMOTE" 2>/dev/null || true; }
# files changed on GitHub after the last send (or since the start when nothing was sent)
changed_since() { local L="$1"; if [ -n "$L" ]; then git -C "$OVL" diff --name-only "$L" "$REMOTE" -- "${WRITTEN[@]}" "${GENERATED[@]}";
                  else git -C "$OVL" ls-tree -r --name-only "$REMOTE"; fi; }
# the GitHub commit up to which Overleaf's edits were brought back: "overleaf <commit>" in the
# message of a pca24/paper commit (fetch prints the command that writes it)
imported_upto() { git -C "$PCA24" log --format=%B -E --grep='overleaf [0-9a-f]{7,40}' -1 -- paper | grep -oE 'overleaf [0-9a-f]{7,40}' | tail -1 | cut -d' ' -f2 || true; }
same_as_paper() { local f="$1"; [ -f "$PAPER/$f" ] && git -C "$OVL" show "$REMOTE:$f" 2>/dev/null | cmp -s - "$PAPER/$f"; }

cmd="${1:-status}"; shift || true
L=$(last_send)

case "$cmd" in
status)
  echo "clone:   $OVL  (branch $BR, GitHub at $(git -C "$OVL" rev-parse --short "$REMOTE"))"
  if [ -n "$L" ]; then echo "last send: $(git -C "$OVL" log -1 --format='%h %ad %s' --date=short "$L")"; else echo "last send: none yet (the next send needs --first)"; fi
  if [ -n "$L" ]; then n=$(git -C "$OVL" rev-list --count "$L..$REMOTE"); echo "commits on GitHub after it (Overleaf pushes): $n"
    [ "$n" -gt 0 ] && git -C "$OVL" log --format='  %h %ad %an: %s' --date=short "$L..$REMOTE"; fi
  echo "files that differ between pca24/paper and GitHub:"
  any=0
  for f in $( { files_in "$PAPER"; git -C "$OVL" ls-tree -r --name-only "$REMOTE"; } | sort -u); do
    case "$f" in main.tex|main_tmlr.tex|main_neuro.tex|sec_*.tex|refs.bib|tmlr.sty|tmlr.bst|elsarticle.cls|elsarticle-harv.bst|numbers.tex|build_info.tex|fig/*) ;; *) echo "  (only on GitHub, not exchanged) $f"; continue;; esac
    if ! same_as_paper "$f"; then any=1
      if [ ! -f "$PAPER/$f" ]; then echo "  only on GitHub: $f"; elif ! git -C "$OVL" cat-file -e "$REMOTE:$f" 2>/dev/null; then echo "  only in pca24/paper: $f"; else echo "  differs: $f"; fi; fi
  done
  [ "$any" = 0 ] && echo "  none"
  ;;

fetch)
  [ -n "$L" ] || die "nothing was sent yet: GitHub holds only Overleaf's initial import"
  n=$(git -C "$OVL" rev-list --count "$L..$REMOTE")
  if [ "$n" = 0 ]; then echo "no Overleaf edits on GitHub since the last send ($(git -C "$OVL" log -1 --format='%h %s' "$L"))"; exit 0; fi
  echo "Overleaf commits on GitHub since the last send:"; git -C "$OVL" log --format='  %h %ad %an: %s' --date=short "$L..$REMOTE"
  gen=$(git -C "$OVL" diff --name-only "$L" "$REMOTE" -- "${GENERATED[@]}")
  [ -n "$gen" ] && echo "WARNING: generated file(s) edited in Overleaf, left out of the patch (edit numbers through paper/numbers_spec.tsv): $gen"
  git -C "$OVL" diff --binary --src-prefix=a/pca24/paper/ --dst-prefix=b/pca24/paper/ "$L" "$REMOTE" -- "${WRITTEN[@]}" > "$PATCH"
  if [ ! -s "$PATCH" ]; then echo "no edits to the written files"; exit 0; fi
  git -C "$OVL" diff --stat "$L" "$REMOTE" -- "${WRITTEN[@]}"
  REPO=$(git -C "$PCA24" rev-parse --show-toplevel)
  echo
  echo "patch: $PATCH  (paths pca24/paper/...).  Read it, then:"
  echo "  cd $REPO && git apply --check $PATCH && git apply $PATCH"
  echo "  (cd pca24 && Rscript paper/check_paper.R)      # Overleaf edits may need % claim: tags, \\V{name}, stamps"
  echo "  git add pca24/paper && git commit -m 'paper: edits made in Overleaf (overleaf $(git -C "$OVL" rev-parse --short "$REMOTE"))'"
  echo "(the 'overleaf <commit>' in the message tells send that these Overleaf edits are in pca24/paper)"
  ;;

send)
  first=0; [ "${1:-}" = "--first" ] && first=1
  [ -z "$(git -C "$PCA24" status --porcelain -- paper)" ] || die "pca24/paper has uncommitted changes: commit them first (the footer names the commit)"
  [ -z "$(git -C "$OVL" status --porcelain)" ] || die "the clone $OVL has local changes"
  if [ -z "$L" ]; then
    [ "$first" = 1 ] || die "first send: run with --first; it replaces Overleaf's initial files: $(git -C "$OVL" ls-tree -r --name-only "$REMOTE" | tr '\n' ' ')"
  else
    for f in $(changed_since "$L"); do
      case " ${GENERATED[*]} " in *" $f "*) die "Overleaf edited the generated file $f: numbers come from paper/numbers_spec.tsv (undo it in Overleaf, push, then send)";; esac
    done
    if [ -n "$(changed_since "$L")" ]; then
      I=$(imported_upto)
      { [ -n "$I" ] && git -C "$OVL" merge-base --is-ancestor "$REMOTE" "$I" 2>/dev/null; } ||
        die "GitHub has Overleaf edits after the last send that pca24/paper has not brought back$( [ -n "$I" ] && echo " (brought back up to $I)"): run  bash paper/sync_overleaf.sh fetch  first"
    fi
  fi
  (cd "$PCA24" && Rscript paper/make_numbers.R --check) || die "the numbers or the tables are not fresh (Rscript paper/run_step.R stale; Rscript paper/make_numbers.R; commit)"
  (cd "$PCA24" && Rscript paper/build.R) || echo "(build.R reported problems; they are in the footer of every page)"
  [ -z "$(git -C "$PCA24" status --porcelain -- paper)" ] || die "the build changed files in pca24/paper: commit them first"
  [ -f "$PAPER/build_info.tex" ] || die "paper/build_info.tex was not written"
  git -C "$OVL" checkout -q "$BR" 2>/dev/null || git -C "$OVL" checkout -q -b "$BR" "$REMOTE"
  git -C "$OVL" merge -q --ff-only "$REMOTE"
  for f in $(files_in "$OVL"); do [ -f "$PAPER/$f" ] || git -C "$OVL" rm -q -- "$f"; done   # removed in pca24/paper
  for f in $(files_in "$PAPER"); do mkdir -p "$OVL/$(dirname "$f")"; cp "$PAPER/$f" "$OVL/$f"; done
  if [ "$first" = 1 ]; then for f in $(git -C "$OVL" ls-tree -r --name-only HEAD); do [ -f "$PAPER/$f" ] || git -C "$OVL" rm -q -- "$f"; done; fi
  git -C "$OVL" add -A -- .
  if git -C "$OVL" diff --cached --quiet; then echo "nothing to send: GitHub already has these files"; exit 0; fi
  c=$(git -C "$PCA24" rev-parse --short HEAD); subj=$(git -C "$PCA24" log -1 --format=%s)
  git -C "$OVL" commit -q -m "pca24 $c: $subj" -m "Sent by pca24/paper/sync_overleaf.sh. The repository is the master copy; edits made in Overleaf come back through 'sync_overleaf.sh fetch'."
  git -C "$OVL" push -q origin "$BR"
  echo "sent $(git -C "$OVL" diff --name-only HEAD~1 HEAD | wc -l) file(s) as $(git -C "$OVL" log -1 --format='%h %s')"
  echo "now in Overleaf: Integrations > GitHub > pull the changes from GitHub"
  ;;

*) die "usage: bash paper/sync_overleaf.sh status | send [--first] | fetch" ;;
esac
