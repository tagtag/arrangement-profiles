#!/usr/bin/env Rscript
# =============================================================================
# check_fresh.R -- is every output table that the paper reads newer than the
# scripts and data it came from?  (records written by run_step.R)
#
#   Rscript paper/check_fresh.R            all steps of paper/steps.tsv
#   Rscript paper/check_fresh.R --selftest
#
# Status per step:
#   FRESH      scripts, inputs and outputs have the recorded md5
#   STALE      something changed since the run (the reasons are listed), or an
#              upstream step is not fresh
#   NO STAMP   the step was never run through run_step.R
#   UNCHECKED  some recorded files are not on this machine (e.g. the raw
#              RunPod results on Claude's machine); what is here matches
# Also lists files under out/ and paper/ that git does not have committed.
# Exit status 1 if any step is STALE or has NO STAMP.
# =============================================================================

get_dir <- function() { a <- commandArgs(trailingOnly = FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)]); if (length(f)) dirname(normalizePath(f)) else getwd() }
source(file.path(get_dir(), "fresh_lib.R"))

report <- function(res) {
  for (n in names(res)) { r <- res[[n]]
    cat(sprintf("%-16s %s\n", n, r$status)); for (w in r$reasons) cat("                   - ", w, "\n", sep = "") }
}

selftest_fresh <- function() {
  root <- tempfile("fresh"); p <- file.path(root, "pca24")
  for (d in c("paper", "R", "data")) dir.create(file.path(p, d), recursive = TRUE)
  writeLines("name\tquantity\tevaluator\tsetting\tsetting_label\treader\tglobs", file.path(p, "sources.tsv"))
  writeLines(c("step\tscript\targs\tinputs\toutputs\tafter",
               "s1\tR/a.R\t\tdata/*.txt\tout/s1/\t-",
               "s2\tR/b.R\t--k 2\tout/s1/o.txt\tout/s2/p.txt;out/s2/q.tsv.gz\ts1"), file.path(p, "paper", "steps.tsv"))
  writeLines("f <- function(x) toupper(x)", file.path(p, "R", "lib.R"))
  writeLines(c('PCA24_R_DIR <- "R"', 'source(file.path(PCA24_R_DIR, "lib.R"))', 'dir.create("out/s1", recursive = TRUE, showWarnings = FALSE)',
               'writeLines(f(readLines("data/x.txt")), "out/s1/o.txt")'), file.path(p, "R", "a.R"))
  writeLines(c('dir.create("out/s2", recursive = TRUE, showWarnings = FALSE)', 'x <- readLines("out/s1/o.txt")',
               'writeLines(rev(x), "out/s2/p.txt")', 'g <- gzfile("out/s2/q.tsv.gz", "w"); writeLines(x, g); close(g)'), file.path(p, "R", "b.R"))
  writeLines(c("a", "b"), file.path(p, "data", "x.txt"))
  source(file.path(get_dir(), "run_step.R"), local = TRUE)     # run_one, run_stale
  R <- fresh_root(p); S <- read_steps(R); st <- function() vapply(check_all(R), `[[`, "", "status")
  quiet <- function(expr) invisible(capture.output(expr))
  ok <- c(no_stamp = all(st() == "NO STAMP"))
  quiet(run_one(R, S[1, ])); quiet(run_one(R, S[2, ]))
  ok["fresh_after_run"] <- all(st() == "FRESH")
  ok["chain_followed"] <- any(grepl("R/lib.R", read_stamp(R, "s1")$files$path))
  cat("f <- function(x) tolower(x)\n", file = file.path(p, "R", "lib.R"))
  r <- check_all(R); ok["sourced_script_changed"] <- r$s1$status == "STALE" && any(grepl("lib.R", r$s1$reasons)) && r$s2$status == "STALE"
  quiet(run_one(R, S[1, ]))
  r <- check_all(R); ok["downstream_input_changed"] <- r$s1$status == "FRESH" && r$s2$status == "STALE" && any(grepl("input changed.*o.txt", r$s2$reasons))
  quiet(run_one(R, S[2, ])); ok["fresh_again"] <- all(st() == "FRESH")
  cat("f <- function(x) toupper(x)\n", file = file.path(p, "R", "lib.R"))
  quiet(rs <- run_stale(R, S)); ok["stale_runs_both"] <- identical(rs$ran, c("s1", "s2")) && rs$ok && all(st() == "FRESH")
  quiet(rs <- run_stale(R, S)); ok["stale_runs_none"] <- length(rs$ran) == 0 && rs$ok
  writeLines(c("a", "c"), file.path(p, "data", "x.txt")); ok["input_changed"] <- st()[["s1"]] == "STALE"
  writeLines(c("a", "b"), file.path(p, "data", "x.txt")); ok["input_restored"] <- st()[["s1"]] == "FRESH"
  writeLines("z", file.path(p, "data", "y.txt")); r <- check_all(R); ok["input_added"] <- any(grepl("input added.*y.txt", r$s1$reasons))
  unlink(file.path(p, "data", "y.txt"))
  writeLines("edited", file.path(p, "out", "s2", "p.txt")); r <- check_all(R); ok["output_edited"] <- r$s2$status == "STALE" && any(grepl("output differs", r$s2$reasons))
  quiet(run_one(R, S[2, ])); ok["gz_by_content"] <- startsWith(read_stamp(R, "s2")$files$md5[grepl("gz$", read_stamp(R, "s2")$files$path)], "gz:")
  qf <- file.path(p, "out", "s2", "q.tsv.gz"); qx <- readLines(qf); Sys.sleep(1.1); g <- gzfile(qf, "w"); writeLines(qx, g); close(g)
  ok["gz_rewritten_same"] <- st()[["s2"]] == "FRESH"
  writeLines("new", file.path(p, "out", "s1", "extra.txt")); r <- check_all(R); ok["stray_output"] <- any(grepl("not written by the recorded run", r$s1$reasons))
  unlink(file.path(p, "out", "s1", "extra.txt"))
  writeLines("stop('boom')", file.path(p, "R", "b.R")); before <- readLines(file.path(p, "out", "STAMPS", "s2.tsv"))
  quiet(run_one(R, S[2, ], force = TRUE, echo = FALSE)); ok["failed_run_keeps_record"] <- identical(before, readLines(file.path(p, "out", "STAMPS", "s2.tsv")))
  S2 <- S; S2$outputs[2] <- "out/s1/o.txt;out/s2/p.txt"     # s2 claims an output of s1
  ok["shared_output_stops"] <- inherits(try(check_all(R, S2), silent = TRUE), "try-error")
  unlink(root, recursive = TRUE)
  print(ok); if (!all(ok)) quit(status = 1); cat("selftest OK\n")
}

main_fresh <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  if ("--selftest" %in% a) return(selftest_fresh())
  R <- fresh_root(dirname(get_dir())); res <- check_all(R)
  cat(sprintf("check_fresh.R  %s  %s\n\n", format(Sys.time()), R$pca24)); report(res)
  u <- git_uncommitted(R)
  if (length(u)) cat("\nnot committed under out/ and paper/:\n", paste0("  ", u, "\n"), sep = "")
  bad <- names(res)[vapply(res, function(r) r$status %in% c("STALE", "NO STAMP"), TRUE)]
  cat(if (length(bad)) sprintf("\nNOT FRESH: %s\n", paste(bad, collapse = ", ")) else "\nALL FRESH (or unchecked here)\n")
  if (length(bad)) quit(status = 1)
}

if (sys.nframe() == 0) main_fresh()
