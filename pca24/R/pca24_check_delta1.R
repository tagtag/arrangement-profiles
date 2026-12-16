#!/usr/bin/env Rscript
# =============================================================================
# pca24_check_delta1.R -- recomputed setting-1 Delta_block against the stored
# setting-1 results
#
# The recomputation (submit_delta1.sh) differs from the runs already in the
# repository only in storing all 24 arrangements ("perms").  So for every text
# its written-arrangement value, the token count L and the midrank of the
# written arrangement must agree with the stored ones:
#   correction/data/runpod_prefix/results_delta   (RunPod A100, float32):
#       five models on the Claude-Gemini and ChatGPT corpora,
#       Qwen3-4B-Base also on Sagawa's corpora
#   order-intervention/results_blkord_sagawa      (PBS cluster CPU, float32):
#       gpt2 ladder on Sagawa's corpora
# Differences of float32 arithmetic on different hardware are expected at the
# 1e-5 level per token (gpt2 against Ref. [1]'s published values: 2.4e-5).
#
# usage: Rscript pca24_check_delta1.R [--d1 DIR] [--out FILE]
# =============================================================================
suppressPackageStartupMessages(library(jsonlite))
a <- commandArgs(trailingOnly = TRUE)
get <- function(flag, default) { i <- match(flag, a); if (is.na(i)) default else a[i + 1] }
sp <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
PCA24 <- dirname(dirname(normalizePath(sp[1]))); REPO <- dirname(PCA24)
D1 <- get("--d1", file.path(PCA24, "delta1"))
OUTF <- get("--out", file.path(PCA24, "out", "check_delta1.txt"))

MODELS <- c("gpt2", "gpt2-medium", "gpt2-large", "gpt2-xl", "Qwen_Qwen3-4B-Base")
SAGAWA <- c("Opus46", "Fable5", "GPT54", "GPT56", "Gemini31")
CORPORA <- c("graphcorpus", "graphcorpus_gpt", SAGAWA)
EXPECT <- c(graphcorpus = 688, graphcorpus_gpt = 159, setNames(rep(200, 5), SAGAWA))

read_json_py <- function(f) {     # Python's NaN / Infinity are not JSON
  txt <- paste(readLines(f, warn = FALSE), collapse = "\n")
  txt <- gsub("(?<=[:\\[,\\s])-?(NaN|Infinity)(?=\\s*[,\\]}])", "null", txt, perl = TRUE)
  fromJSON(txt, simplifyVector = FALSE)
}
read_recs <- function(files) {
  rows <- list()
  for (f in files) {
    d <- read_json_py(f)
    for (r in d$records)
      rows[[length(rows) + 1]] <- data.frame(
        category = r$category, index = as.integer(r$index), T = as.integer(r$T),
        written = as.numeric(r$sigma_written), pct = as.numeric(r$percentile_written),
        sd = as.numeric(r$sigma_sd), prefix = isTRUE(d$prefix_space),
        has_perms = !is.null(r$perms), stringsAsFactors = FALSE)
  }
  if (length(rows)) do.call(rbind, rows) else NULL
}

out <- c(sprintf("# pca24_check_delta1.R  %s  host %s", format(Sys.time()), Sys.info()[["nodename"]]),
         sprintf("# recomputed: %s", sub(paste0(normalizePath(REPO), "/"), "", normalizePath(file.path(D1, "results")), fixed = TRUE)),
         "model               corpus           n_new/expected  stored  matched  T_equal  max|dW|    median|dW|  max|dSD|   midrank_differs  verdict")
allok <- TRUE; nbad <- 0
TOL <- 1e-3   # per token; float32 on CPU vs A100 is expected near 1e-5
for (m in MODELS) for (c in CORPORA) {
  new <- read_recs(Sys.glob(file.path(D1, "results", sprintf("blkord_%s__%s__*-*.json", m, c))))
  sf <- file.path(REPO, "correction/data/runpod_prefix/results_delta", sprintf("blkord_%s__%s__0-1.json", m, c))
  if (!file.exists(sf) && c %in% SAGAWA)
    sf <- file.path(REPO, "order-intervention/results_blkord_sagawa", sprintf("blkord_%s__%s__0-1.json", m, c))
  old <- if (file.exists(sf)) read_recs(sf) else NULL
  nn <- if (is.null(new)) 0 else nrow(new)
  if (nn < EXPECT[[c]]) allok <- FALSE
  if (is.null(new) || is.null(old)) {
    out <- c(out, sprintf("%-19s %-16s %4d/%-4d       %s", m, c, nn, EXPECT[[c]],
                          if (is.null(old)) "no stored file" else "nothing recomputed yet"))
    next
  }
  if (anyDuplicated(paste(new$category, new$index))) { allok <- FALSE; out <- c(out, paste("  DUPLICATE texts in", m, c)) }
  if (!all(new$has_perms) || !all(new$prefix)) { allok <- FALSE; out <- c(out, paste("  records without perms or without the leading space:", m, c)) }
  x <- merge(new, old, by = c("category", "index"), suffixes = c(".new", ".old"))
  dW <- abs(x$written.new - x$written.old)
  good <- nrow(x) == nn && all(x$T.new == x$T.old) && max(dW) < TOL
  if (!good) nbad <- nbad + 1
  out <- c(out, sprintf("%-19s %-16s %4d/%-4d    %5d    %5d    %5d  %.2e   %.2e   %.2e   %-15d  %s",
                        m, c, nn, EXPECT[[c]], nrow(old), nrow(x), sum(x$T.new == x$T.old),
                        max(dW), median(dW), max(abs(x$sd.new - x$sd.old)),
                        sum(abs(x$pct.new - x$pct.old) > 1e-9), if (good) "ok" else "CHECK"))
}
out <- c(out, "",
         "dW: written-arrangement Delta_block (per token), recomputed minus stored.",
         "midrank_differs: texts whose written-arrangement midrank among the 24 changed",
         "  (only near-ties can change; a large count means the two runs differ).",
         sprintf("verdict ok: every recomputed text matched, same L, max|dW| < %g.", TOL),
         if (allok) "ALL TEXTS RECOMPUTED" else "NOT COMPLETE (see the n_new column)",
         if (nbad == 0) "ALL ROWS ok" else sprintf("%d row(s) to CHECK", nbad))
dir.create(dirname(OUTF), recursive = TRUE, showWarnings = FALSE)
writeLines(out, OUTF); cat(out, sep = "\n")
quit(status = if (allok) 0 else 1)
