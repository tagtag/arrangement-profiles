#!/usr/bin/env Rscript
# =============================================================================
# run_step.R -- run analysis steps of paper/steps.tsv and record what they read
# and wrote (out/STAMPS/<step>.tsv), so that check_fresh.R can tell later
# whether an output table is older than the scripts or data it came from
#
#   Rscript paper/run_step.R meanlogp            one step
#   Rscript paper/run_step.R pca cyclic          several, in the order given
#   Rscript paper/run_step.R all                 every step, in the order of steps.tsv
#   Rscript paper/run_step.R stale               every step that check_fresh.R would not call
#                                                FRESH, in the order of steps.tsv (a step made
#                                                stale by an upstream rerun is run too)
#   Rscript paper/run_step.R --list              the steps and their commands
#   options: --force  run even if an upstream step is not fresh
#
# Run from pca24/ (any directory works: the paths are taken from this file).
# A failed step writes no record; its old record, if any, stays, and
# check_fresh.R then shows the half-written outputs as changed.
# =============================================================================

get_dir <- function() { a <- commandArgs(trailingOnly = FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)]); if (length(f)) dirname(normalizePath(f)) else getwd() }
source(file.path(get_dir(), "fresh_lib.R"))

run_one <- function(R, s, force = FALSE, rscript = file.path(R.home("bin"), "Rscript"), echo = "") {
  if (!force) {
    res <- check_all(R)
    bad <- Filter(function(u) res[[u]]$status %in% c("STALE", "NO STAMP"), split_list(s$after))
    if (length(bad)) { cat(sprintf("== %s: NOT RUN, upstream step(s) not fresh: %s (run them first, or --force)\n", s$step, paste(bad, collapse = ", "))); return(FALSE) }
  }
  args <- if (nzchar(s$args)) strsplit(s$args, " +")[[1]] else character()
  cmd <- paste(c("Rscript", s$script, args), collapse = " ")
  cat(sprintf("== %s: %s  (in %s)\n", s$step, cmd, R$pca24))
  old <- setwd(R$pca24); on.exit(setwd(old))
  st <- system2(rscript, c(s$script, args), stdout = echo, stderr = echo)
  if (st != 0) { cat(sprintf("== %s: FAILED (exit %d): no record written\n", s$step, st)); return(FALSE) }
  f <- write_stamp(R, s, cmd)
  cat(sprintf("== %s: done, record %s\n", s$step, rel_to_repo(R, f)))
  TRUE
}

run_stale <- function(R, steps = read_steps(R), force = FALSE) {
  ran <- character(); ok <- TRUE
  for (w in steps$step) {
    st <- check_all(R, steps)[[w]]$status          # re-checked before each step: an upstream rerun can change it
    if (st == "FRESH") { cat(sprintf("== %s: fresh, not run\n", w)); next }
    if (st == "UNCHECKED") { cat(sprintf("== %s: UNCHECKED here (recorded files missing on this machine), not run\n", w)); next }
    ran <- c(ran, w); ok <- run_one(R, steps[steps$step == w, ], force) && ok
  }
  list(ran = ran, ok = ok)
}

main_run <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  R <- fresh_root(dirname(get_dir())); steps <- read_steps(R)
  if ("--list" %in% a || !length(a)) { for (i in seq_len(nrow(steps))) cat(sprintf("%-16s Rscript %s %s\n", steps$step[i], steps$script[i], steps$args[i])); return(invisible()) }
  force <- "--force" %in% a; want <- setdiff(a, "--force")
  if (identical(want, "stale")) { r <- run_stale(R, steps, force); if (!r$ok) quit(status = 1); return(invisible()) }
  if (identical(want, "all")) want <- steps$step
  unknown <- setdiff(want, steps$step); if (length(unknown)) stop("unknown step(s): ", paste(unknown, collapse = ", "))
  ok <- vapply(want, function(w) run_one(R, steps[steps$step == w, ], force), TRUE)
  if (!all(ok)) quit(status = 1)
}

if (sys.nframe() == 0) main_run()
