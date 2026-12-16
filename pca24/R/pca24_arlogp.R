#!/usr/bin/env Rscript
# =============================================================================
# pca24_arlogp.R -- the autoregressive models' log P itself over the 24 orders:
# check of the RunPod rerun (pca24/arlogp) and the same analysis as
# pca24_meanlogp.R for the part that Delta drops
#
# The rerun stores, for every arrangement, Delta_block ("perms", exactly as the
# delta1 rerun) and the log P of the arrangement ("logp"), for gpt2,
# gpt2-medium, gpt2-large, gpt2-xl and Qwen3-4B-Base in setting 1 (leading
# space, re-tokenized), float32.  X(pi) = logp(pi) / T splits into a
# reversal-antisymmetric half, which is Delta / 2, and a symmetric half (with
# the level), which no Delta contains.
#
# Checks (STOP = the script stops):
#   1. STOP  1847 texts per model, none twice, 4 sentence blocks, 24 orders
#   2. STOP  Delta = (logp(pi) - logp(rev pi)) / T for every order (< 1e-9)
#   3.       against the stored delta1 run (sources.tsv rows delta1_*): the
#            same texts and T; |Delta new - stored| (max, median); the cyclic
#            contrast AUC new and stored.  CHECK if T differs, the median
#            > 1e-5 or the AUCs differ by more than 0.005.  (The first run on
#            2026-12-07 used median > 1e-6 and flagged gpt2, gpt2-medium and
#            Qwen3-4B at medians of 1.5e-6 to 3e-6 with identical AUCs: float32
#            on another GPU type, RTX PRO 4500 against A100 for delta1.)
# Analysis of X (fixed before the results were seen; the same steps and the
# same pre-specified contrast as pca24_meanlogp.R for M of the masked models):
#   S_4 components (LDA, 10-fold x 5 CV AUC), first-order coefficients,
#   symmetric / antisymmetric halves, hold-out across corpus sets, sentence
#   effects, length control, and adjacency regardless of direction with the
#   main contrast AB, BC, CD vs AC, BD, AD (raw and second-order part).
# Texts in byte order of corpus|category|index; numbers in the tables to 10
# significant digits; generator rows in byte order (files do not depend on the
# locale or the BLAS library).
#
# Output (--out, default pca24/out/arlogp): compare.tsv, isotypic.tsv,
#   poly_coef.tsv, sym_anti.tsv, holdout.tsv, sentence_effects.tsv,
#   length_control.tsv, sentence_words.tsv, first_order_tables.tsv/.pdf,
#   adjacency.tsv, adjacency.pdf, log.txt
# usage: Rscript R/pca24_arlogp.R [--dir pca24/arlogp_run] [--out DIR] [--stored delta1]
#        Rscript R/pca24_arlogp.R --selftest
# =============================================================================

get_script_dir <- function() {
  a <- commandArgs(trailingOnly = FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)])
  if (length(f)) dirname(normalizePath(f)) else getwd()
}
if (!exists("PCA24_R_DIR")) PCA24_R_DIR <- get_script_dir()
source(file.path(PCA24_R_DIR, "pca24_meanlogp.R"))     # adjacency_rows, round_df + sigma_direction / run helpers

AR_MODELS <- c("gpt2" = "gpt2", "gpt2-medium" = "gpt2-medium", "gpt2-large" = "gpt2-large", "gpt2-xl" = "gpt2-xl",
               "Qwen_Qwen3-4B-Base" = "Qwen3-4B")          # file tag = label used in sources.tsv rows delta1_<label>
N_EXPECT <- 1847

read_logp <- function(files) {
  rows <- list(); X <- list()
  for (f in files) { d <- read_json_py(f); corpus <- corpus_of_file(f)
    for (r in d$records) { if (is.null(r$logp) || length(r$logp) != 24) next
      rows[[length(rows) + 1]] <- paste(corpus, r$category, r$index, sep = "|")
      X[[length(X) + 1]] <- vapply(PT$keys, function(k) as.numeric(r$logp[[k]]), 0) / as.numeric(r$T) } }
  M <- do.call(rbind, X); colnames(M) <- PT$labels; rownames(M) <- unlist(rows); M
}

cyclic_auc <- function(X, cz) { FW <- c("ABCD", "BCDA", "CDAB", "DABC"); RV <- c("DCBA", "ADCB", "BADC", "CBAD")
  c <- rowSums(X[, FW, drop = FALSE]) - rowSums(X[, RV, drop = FALSE]); auc_of(c, cz) }

plot_adjacency_ar <- function(adj, models, pdf_file) {
  pdf(pdf_file, width = 15, height = 4.6); xs <- c(names(PAIRS), "chain_vs_other")
  for (pt in c("raw", "second_order")) {
    op <- par(mfrow = c(1, length(models)), mar = c(4.5, 4.5, 3, 1), oma = c(2.5, 0, 1.8, 0))
    sub <- adj[adj$part == pt & adj$group %in% SETS, ]; lim <- range(c(sub$ci_lo, sub$ci_hi, 0))
    for (m in models) {
      plot(NA, xlim = c(0.5, length(xs) + 0.5), ylim = lim, xaxt = "n", xlab = "", ylab = "causal - non-causal  [log P per token]", main = m, cex.main = 1)
      abline(h = 0, col = "grey60"); abline(v = 6.5, col = "grey85")
      axis(1, seq_along(xs), sub("chain_vs_other", "AB,BC,CD\nvs others", xs), tick = FALSE, cex.axis = 0.8, gap.axis = -1)
      for (j in seq_along(SETS)) { r <- sub[sub$model == m & sub$group == SETS[j], ]; x <- match(r$pair, xs) + (j - 2) * 0.2
        segments(x, r$ci_lo, x, r$ci_hi, col = SET_COL[SETS[j]], lwd = 2); points(x, r$diff, pch = SET_PCH[SETS[j]], col = SET_COL[SETS[j]], cex = 1.1) }
    }
    mtext(sprintf("Autoregressive models, log P of the arrangement: adjacent rather than apart%s (mean, 95%% CI)",
                  if (pt == "raw") "" else ", second-order part only"), side = 3, outer = TRUE, line = 0.4, cex = 0.85)
    par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE); plot.new()
    legend("bottom", legend = SET_LAB, col = SET_COL, pch = SET_PCH, lwd = 2, horiz = TRUE, bty = "n", cex = 0.9)
    par(op)
  }
  invisible(dev.off())
}

# ------------------------------------------------------------------ selftest --
selftest_ar <- function() {
  td <- tempfile(); dir.create(td); f <- file.path(td, "blkord_X__Fable5__0-1.json"); set.seed(6)
  recs <- lapply(0:2, function(i) { sc <- setNames(-runif(24, 50, 90), PT$keys); T <- 40
    sig <- sapply(seq_along(PT$keys), function(k) (sc[k] - sc[PT$rev[k]]) / T); names(sig) <- PT$keys
    list(category = "causal", index = i, T = T, n_blocks = 4, sigma_written = unname(sig["0,1,2,3"]), perms = as.list(sig), logp = as.list(sc)) })
  writeLines(jsonlite::toJSON(list(prefix_space = TRUE, rearrange = "text", records = recs), auto_unbox = TRUE, digits = NA), f)
  X <- read_logp(f); D <- t(sapply(recs, function(r) unlist(r$perms)[PT$keys]))
  ok <- c(read_rows = nrow(X) == 3 && all(rownames(X) == paste0("Fable5|causal|", 0:2)),
          delta_from_logp = max(abs((X - X[, PT$rev]) - D)) < 1e-12,
          antisym_is_half = max(abs((X - X[, PT$rev]) / 2 - X %*% P_ANT)) < 1e-12)
  print(ok); if (!all(ok)) quit(status = 1); cat("selftest OK\n")
}

# ---------------------------------------------------------------------- main --
main_ar <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  if ("--selftest" %in% a) { selftest(); selftest_mlp(); return(selftest_ar()) }
  arg <- function(k, def) { i <- match(k, a); if (is.na(i)) def else a[i + 1] }
  dir <- arg("--dir", file.path(PCA24, "arlogp_run")); outdir <- arg("--out", file.path(PCA24, "out", "arlogp"))
  stored <- arg("--stored", "delta1")
  folds <- as.integer(arg("--folds", 10)); reps <- as.integer(arg("--reps", 5)); seed <- as.integer(arg("--seed", 1))
  dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
  sink(file.path(outdir, "log.txt"), split = TRUE)
  cat("pca24_arlogp.R  ", format(Sys.time()), "  folds", folds, " reps", reps, " seed", seed, "\nresults:", sub(paste0(normalizePath(REPO), "/"), "", normalizePath(dir), fixed = TRUE), "\n\n")
  selftest(); selftest_mlp(); selftest_ar()
  mf <- file.path(dir, "MD5SUMS_results.txt")
  if (file.exists(mf)) { m <- read.table(mf, stringsAsFactors = FALSE, col.names = c("md5", "file")); got <- unname(tools::md5sum(file.path(dir, m$file)))
    cat(sprintf("\nMD5SUMS_results.txt: %d files, %d match\n", nrow(m), sum(got == m$md5, na.rm = TRUE)))
    if (any(is.na(got) | got != m$md5)) stop("result files differ from MD5SUMS_results.txt") }
  src <- read_sources(); meta <- build_meta(); cmp <- list(); iso <- poly <- adj <- det <- list(); complete <- TRUE
  for (tag in names(AR_MODELS)) {
    lab <- AR_MODELS[[tag]]; files <- sort(Sys.glob(file.path(dir, "results", sprintf("blkord_%s__*-*.json", tag))), method = "radix")
    cat(sprintf("\n== %s: %d files\n", lab, length(files))); if (!length(files)) { complete <- FALSE; cat("  no files\n"); next }
    New <- extract_source(data.frame(name = paste0("arlogp_", lab), reader = "blkord_perms", quantity = "delta", stringsAsFactors = FALSE), files, meta)
    cat(New$log, sep = "\n")
    LP <- read_logp(files); LP <- LP[New$meta$key, , drop = FALSE]
    o <- order(New$meta$key, method = "radix"); v <- New$meta[o, ]; D <- New$X[o, , drop = FALSE]; X <- LP[o, , drop = FALSE]; cz <- v$category == "causal"
    dmax <- max(abs((X - X[, PT$rev]) - D))
    cat(sprintf("  1. texts %d (expected %d), skipped %d\n  2. max |Delta - (logp - logp of reverse)/T| %.2e\n",
                nrow(v), N_EXPECT, if (is.null(New$skipped)) 0 else nrow(New$skipped), dmax))
    if (nrow(v) != N_EXPECT) { complete <- FALSE; cat("  NOT COMPLETE\n") }
    if (dmax >= 1e-9) stop("check 2 failed for ", lab)
    srow <- src[src$name == paste0(stored, "_", lab), ]; sf <- if (nrow(srow)) source_files(srow) else character()
    if (length(sf)) {
      Old <- extract_source(srow, sf, meta); k <- intersect(v$key, Old$meta$key); i1 <- match(k, v$key); i2 <- match(k, Old$meta$key)
      dd <- abs(D[i1, ] - Old$X[i2, ]); Tdiff <- sum(v$T[i1] != Old$meta$T[i2])
      cmp[[lab]] <- data.frame(model = lab, stored = srow$name, n_new = nrow(v), n_stored = nrow(Old$meta), n_matched = length(k), T_differs = Tdiff,
                               delta_max = max(dd), delta_median = median(dd), cyclic_AUC_new = cyclic_auc(D, cz),
                               cyclic_AUC_stored = cyclic_auc(Old$X, Old$meta$category == "causal"),
                               verdict = "")
      cmp[[lab]]$verdict <- with(cmp[[lab]], if (T_differs == 0 && delta_median <= 1e-5 && abs(cyclic_AUC_new - cyclic_AUC_stored) <= 0.005) "ok" else "CHECK")
      with(cmp[[lab]], cat(sprintf("  3. against %s: matched %d of %d / %d, T differs %d; |Delta new - stored| max %.2e median %.2e; cyclic AUC new %.3f stored %.3f  -> %s\n",
                                   stored, n_matched, n_new, n_stored, T_differs, delta_max, delta_median, cyclic_AUC_new, cyclic_AUC_stored, verdict)))
    } else cat("  3. stored run", paste0(stored, "_", lab), "not found: no comparison\n")
    d0 <- list(v = v, X = X, cz = cz); s <- paste0("logp_", lab)
    iso[[lab]] <- iso_rows(s, d0, folds, reps, seed); poly[[lab]] <- poly_rows(s, d0)
    det[[lab]] <- detail_rows(s, d0, folds, reps, seed, meta); adj[[lab]] <- adjacency_rows(lab, "logp", X, v, cz)
  }
  if (!length(iso)) { sink(); stop("no results read") }
  iso <- do.call(rbind, iso); poly <- do.call(rbind, poly); adj <- do.call(rbind, adj); cmp <- if (length(cmp)) do.call(rbind, cmp) else NULL
  get <- function(k) do.call(rbind, lapply(det, `[[`, k))
  sa <- get("sa"); ho <- get("ho"); se <- get("se"); lc <- get("lc"); words <- get("words"); tab <- get("tab")
  se <- se[order(se$source, se$effect, se$group, se$sentence, method = "radix"), ]; rownames(se) <- NULL
  tabs <- list(compare.tsv = cmp, isotypic.tsv = iso, poly_coef.tsv = poly, sym_anti.tsv = sa, holdout.tsv = ho, sentence_effects.tsv = se,
               length_control.tsv = lc, sentence_words.tsv = words, first_order_tables.tsv = tab, adjacency.tsv = adj)
  for (fn in names(tabs)) if (!is.null(tabs[[fn]])) write_tsv(round_df(tabs[[fn]]), file.path(outdir, fn))
  op <- options(width = 220, digits = 3); models <- unique(adj$model)
  cat("\n== 1. S_4 components of log P / T: share of d, LDA within / without (CV AUC) ==\n")
  for (s in unique(iso$source)) { r <- iso[iso$source == s, ]
    cat(sprintf("\n%-20s n=%d (causal %d)  full LDA dim %d: D %.3f  AUC in %.3f  cv %.3f\n", s, r$n[1], r$n_causal[1], r$full_dim[1], r$full_D[1], r$full_AUC_in[1], r$full_AUC_cv[1]))
    pr(r[, c("component", "dim", "var_share", "d_share", "only_dim", "only_D", "only_AUC_cv", "without_D", "without_AUC_cv")]) }
  cat("\n== 2. symmetric / antisymmetric halves: LDA, CV AUC ==\n"); pr(sa)
  cat("\n== 3. hold-out across corpus sets: fitted on one set, AUC on the others (one-sided Wilcoxon) ==\n")
  pr(ho[!ho$in_sample & ho$subspace %in% c("full", "level", "sym_no_level", "antisymmetric"), c("source", "subspace", "fit_on", "test_on", "AUC", "p_one_sided")])
  cat("\n== 4. first-order coefficients, all corpora: t (share of the difference) ==\n")
  for (s in unique(poly$source)) { r <- poly[poly$source == s & poly$corpus_set == "all", ]
    M <- matrix(sprintf("%+5.1f (%2.0f%%)", r$t, 100 * r$share_of_diff), 3, 3, byrow = TRUE,
                dimnames = list(paste0("item_", colnames(QPOLY)), paste0("pos_", colnames(QPOLY))))
    cat(sprintf("\n%s\n", s)); print(noquote(M)) }
  cat("\n== 5. sentence effects (ends minus middle), all corpora ==\n")
  pr(se[se$effect == "ends_minus_middle" & se$group == "all", c("source", "sentence", "diff", "t", "p")])
  cat("\n== 6. adjacency regardless of direction (pre-specified), causal - non-causal ==\n")
  for (pt in c("raw", "second_order")) { cat(sprintf("\n-- %s\n", pt))
    for (m in models) { r <- adj[adj$model == m & adj$part == pt & adj$group %in% c("all", SETS), ]
      M <- sapply(c("all", SETS), function(g) sapply(c(names(PAIRS), "chain_vs_other"), function(pp) { x <- r[r$group == g & r$pair == pp, ]
        sprintf("%+.4f (t %+5.1f)", x$diff, x$t) })); cat(" ", m, "\n"); print(noquote(M)) } }
  cat("\n   chain_vs_other as a single feature: AUC, all corpora and by corpus set:\n")
  x <- adj[adj$pair == "chain_vs_other" & adj$group %in% c("all", SETS), ]
  pr(reshape(x[, c("model", "part", "group", "AUC")], idvar = c("model", "part"), timevar = "group", direction = "wide"))
  cat("\n   chain_vs_other (raw), by generator:\n")
  pr(adj[adj$part == "raw" & adj$pair == "chain_vs_other" & grepl("^gen:", adj$group), c("model", "group", "n_causal", "n_noncausal", "diff", "t", "p")])
  options(op)
  plot_tables(tab, unique(tab$source), file.path(outdir, "first_order_tables.pdf"))
  plot_adjacency_ar(adj, models, file.path(outdir, "adjacency.pdf"))
  cat("\n", if (complete) "ALL MODELS COMPLETE" else "NOT COMPLETE", "\n")
  if (!is.null(cmp)) cat(if (all(cmp$verdict == "ok")) "ALL ROWS ok" else "some row(s) to CHECK (see check 3)", "\n")
  cat("written:", paste(list.files(outdir), collapse = ", "), "\n"); sink()
  if (!complete) quit(status = 1)
}

if (sys.nframe() == 0) main_ar()
