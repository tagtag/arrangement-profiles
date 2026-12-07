#!/usr/bin/env Rscript
# =============================================================================
# pca24_meanlogp.R -- the part of log P that neither Delta nor sigma contains:
# the reversal-symmetric half of the mean of the two assembly directions
#
# Per text, the masked models give 48 numbers: L(pi) = log P_l2r(x_pi) / T and
# R(pi) = log P_r2l(x_pi) / T over the 24 orders (stored by block_sigma_fb.py,
# sources.tsv rows sigma_LLaDA, sigma_iLLaDA, sigma_bert-base).  With
# M = (L + R) / 2 and sigma = L - R, each splits into a reversal-symmetric and
# an antisymmetric half (12 + 12):
#     M antisymmetric      = (Delta_l2r + Delta_r2l) / 2  (cyclic pattern; pca24_cyclic_dirs.R)
#     sigma antisymmetric  = Delta_l2r - Delta_r2l
#     sigma symmetric      (A at the ends; pca24_sigma_direction.R, pca24_sigblk_*.R)
#     M symmetric          how likely an order is regardless of its direction,
#                          including the level (mean over the 24 orders) -- in
#                          no Delta and in no sigma; looked at here
# Delta_l2r = M antisymmetric + (sigma antisymmetric) / 2.
#
# Fixed before the results were seen:
#   1. M through the same steps as sigma in pca24_sigma_direction.R (its
#      functions, unchanged): S_4 components (share of the causal - non-causal
#      difference, LDA with 10-fold x 5 cross-validated AUC within and without
#      each), first-order coefficients, symmetric / antisymmetric halves,
#      hold-out across corpus sets (fit on Sagawa's corpora or on ours, AUC on
#      the others), per-sentence ends-minus-middle and first-minus-last effects,
#      length control for sentence A.  L alone (one direction, what an
#      autoregressive model gives) through the S_4 components for comparison.
#   2. Adjacency regardless of direction: for each pair of sentences, the mean
#      over the 12 orders where the two stand next to each other minus the mean
#      over the 12 where they do not, causal vs non-causal (Welch).  Main
#      contrast: the pairs that follow each other in the written order (AB, BC,
#      CD) against the others (AC, BD, AD).  Also its second-order part (the
#      [2,2] component, i.e. with all position-of-sentence effects removed).
#      In that part a pair and its complement coincide (AB = CD, BC = AD,
#      AC = BD): only the three ways of splitting A-D into two pairs differ,
#      and chain_vs_other there is 2 (AB - AC) / 3.  Each row also gives the AUC
#      of the per-text effect as a single feature (causal higher).
#      These rows for M are pre-specified; the same rows for sigma and L are
#      exploratory (for sigma, written after seeing pca24_sigblk_decomp.R:
#      A at the ends = B, C, D standing together).
# Texts are put in a fixed order (corpus|category|index, byte order) first, so
# the cross-validation folds do not depend on the locale; numbers in the
# tables are written to 10 significant digits, so the files do not depend on
# the BLAS library.  No new model
# computation.
#
# Output (--out, default pca24/out/meanlogp): isotypic.tsv (M and L),
#   poly_coef.tsv, sym_anti.tsv, holdout.tsv, sentence_effects.tsv,
#   length_control.tsv, sentence_words.tsv, first_order_tables.tsv/.pdf,
#   adjacency.tsv, adjacency.pdf, log.txt
# usage: Rscript R/pca24_meanlogp.R [--out DIR] [--folds 10] [--reps 5] [--seed 1]
#        Rscript R/pca24_meanlogp.R --selftest
# =============================================================================

get_script_dir <- function() {
  a <- commandArgs(trailingOnly = FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)])
  if (length(f)) dirname(normalizePath(f)) else getwd()
}
if (!exists("PCA24_R_DIR")) PCA24_R_DIR <- get_script_dir()
source(file.path(PCA24_R_DIR, "pca24_sigma_l2r_r2l.R"))   # extract_dirs + pca24_sigma_direction.R (PROJ, SUB, iso_rows, poly_rows, detail_rows, ...)

ROWS <- c(LLaDA = "sigma_LLaDA", iLLaDA = "sigma_iLLaDA", bert = "sigma_bert-base")
PAIRS <- list(AB = c(1, 2), BC = c(2, 3), CD = c(3, 4), AC = c(1, 3), BD = c(2, 4), AD = c(1, 4))
CHAIN <- c("AB", "BC", "CD")
ADJ <- sapply(PAIRS, function(p) as.numeric(abs(pos_of[, p[1]] - pos_of[, p[2]]) == 1))     # 24 x 6, 12 ones per column
ADJ_W <- (2 * ADJ - 1) / 12                                                                  # f %*% ADJ_W = mean(adjacent) - mean(not)

adjacency_per_text <- function(X) {
  E <- X %*% ADJ_W; colnames(E) <- names(PAIRS)
  cbind(E, chain_vs_other = rowMeans(E[, CHAIN, drop = FALSE]) - rowMeans(E[, setdiff(names(PAIRS), CHAIN), drop = FALSE]))
}

adjacency_rows <- function(model, quantity, X, v, cz) {
  gens <- sort(unique(v$generator), method = "radix")          # byte order: the same on every machine
  groups <- c(list(all = rep(TRUE, nrow(X))), setNames(lapply(SETS, function(cs) v$corpus_set == cs), SETS),
              setNames(lapply(gens, function(g) v$generator == g), paste0("gen:", gens)))
  parts <- list(raw = X, second_order = X %*% PROJ[["[2,2]"]])
  do.call(rbind, lapply(names(parts), function(pt) { E <- adjacency_per_text(parts[[pt]])
    do.call(rbind, lapply(names(groups), function(g) { k <- groups[[g]]; if (sum(k & cz) < 2 || sum(k & !cz) < 2) return(NULL)
      do.call(rbind, lapply(colnames(E), function(pp) { w <- welch(E[k & cz, pp], E[k & !cz, pp])
        data.frame(model = model, quantity = quantity, part = pt, pair = pp, group = g, n_causal = sum(k & cz), n_noncausal = sum(k & !cz),
                   mean_causal = mean(E[k & cz, pp]), mean_noncausal = mean(E[k & !cz, pp]),
                   diff = w[["diff"]], ci_lo = w[["lo"]], ci_hi = w[["hi"]], t = w[["t"]], p = w[["p"]],
                   AUC = auc_of(E[k, pp], cz[k]), row.names = NULL) })) })) }))
}

plot_adjacency <- function(adj, pdf_file) {
  pdf(pdf_file, width = 12, height = 4.6)
  pages <- list(c("mean", "raw", "M = (log P_l2r + log P_r2l) / 2: adjacent rather than apart"),
                c("mean", "second_order", "M, second-order part only ([2,2]; position effects removed)"),
                c("sigma", "raw", "sigma (exploratory): adjacent rather than apart"))
  xs <- c(names(PAIRS), "chain_vs_other")
  for (pg in pages) {
    op <- par(mfrow = c(1, length(ROWS)), mar = c(4.5, 4.5, 3, 1), oma = c(2.5, 0, 1.8, 0))
    sub <- adj[adj$quantity == pg[1] & adj$part == pg[2] & adj$group %in% SETS, ]; lim <- range(c(sub$ci_lo, sub$ci_hi, 0))
    for (m in names(ROWS)) {
      plot(NA, xlim = c(0.5, length(xs) + 0.5), ylim = lim, xaxt = "n", xlab = "", ylab = "causal - non-causal  [per token]", main = m, cex.main = 1)
      abline(h = 0, col = "grey60"); abline(v = 6.5, col = "grey85")
      axis(1, seq_along(xs), sub("chain_vs_other", "AB,BC,CD\nvs others", xs), tick = FALSE, cex.axis = 0.85, gap.axis = -1)
      for (j in seq_along(SETS)) { r <- sub[sub$model == m & sub$group == SETS[j], ]; x <- match(r$pair, xs) + (j - 2) * 0.2
        segments(x, r$ci_lo, x, r$ci_hi, col = SET_COL[SETS[j]], lwd = 2); points(x, r$diff, pch = SET_PCH[SETS[j]], col = SET_COL[SETS[j]], cex = 1.2) }
    }
    mtext(paste0(pg[3], ", per sentence pair (mean, 95% CI)"), side = 3, outer = TRUE, line = 0.4, cex = 0.85)
    par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE); plot.new()
    legend("bottom", legend = SET_LAB, col = SET_COL, pch = SET_PCH, lwd = 2, horiz = TRUE, bty = "n", cex = 0.9)
    par(op)
  }
  invisible(dev.off())
}

# numbers in the tables to 10 significant digits: matrix products differ in the last digits between BLAS
# libraries (reference BLAS here, OpenBLAS on the cluster), and that should not change the files' md5
round_df <- function(d) { d[] <- lapply(d, function(x) if (is.double(x)) signif(x, 10) else x); d }

# ------------------------------------------------------------------ selftest --
selftest_mlp <- function() {
  ok <- c(adj_twelve   = all(colSums(ADJ) == 12),
          adj_sum_zero = max(abs(rowSums(2 * ADJ - 1))) < 1e-12,                       # every order has 3 adjacent pairs of 6
          adj_reversal = max(abs(REV %*% ADJ - ADJ)) < 1e-12,
          adj_no_211   = max(abs(PROJ[["[2,1,1]"]] %*% ADJ)) < 1e-10 && max(abs(PROJ[["[1,1,1,1]"]] %*% ADJ)) < 1e-10,
          adj_in_22    = all(apply(PROJ[["[2,2]"]] %*% (2 * ADJ - 1), 2, function(x) sum(x^2)) > 1e-6))
  set.seed(4); n <- 600; cz <- rep(c(TRUE, FALSE), each = n / 2)
  X <- matrix(rnorm(n * 24, sd = 0.3), n, 24) + outer(rnorm(n), rep(1, 24)); colnames(X) <- PT$labels
  X[cz, ] <- X[cz, ] + rep(0.2 * ADJ[, "BC"], each = n / 2)                                  # causal: higher when B and C stand together
  v <- data.frame(corpus_set = rep(SETS, length.out = n), generator = "g", stringsAsFactors = FALSE)
  a <- adjacency_rows("t", "mean", X, v, cz); g <- function(pp, pt = "raw", col = "diff") a[a$part == pt & a$pair == pp & a$group == "all", col]
  # of the 12 orders with a pair together, B and C stand together in 4 if the pair shares B or C, in 8 if not (AD):
  # so AB, AC, BD, CD show -0.2/3 and AD +0.2/3
  ok["planted_pair"]  <- abs(g("BC") - 0.2) < 0.03 && g("BC", col = "t") > 5 &&
                         all(abs(sapply(c("AB", "AC", "BD", "CD"), g) + 0.2 / 3) < 0.03) && abs(g("AD") - 0.2 / 3) < 0.03
  ok["planted_chain"] <- g("chain_vs_other", col = "t") > 3
  ok["second_order"]  <- g("BC", "second_order", "t") > 3
  ok["pairings"]      <- abs(g("AB", "second_order") - g("CD", "second_order")) < 1e-12 &&
                         abs(g("BC", "second_order") - g("AD", "second_order")) < 1e-12 && abs(g("AC", "second_order") - g("BD", "second_order")) < 1e-12
  X2 <- X; X2[cz, ] <- X2[cz, ] - rep(0.1 * (pos_of[, 1] %in% c(1, 4)), each = n / 2)        # a pure position effect of A ...
  a2 <- adjacency_rows("t", "mean", X2, v, cz); d1 <- a2$diff[a2$part == "second_order" & a2$group == "all"]
  d0 <- a$diff[a$part == "second_order" & a$group == "all"]
  ok["position_free"] <- max(abs(d1 - d0)) < 1e-12                                          # ... does not reach the second-order part
  print(ok); if (!all(ok)) quit(status = 1); cat("selftest OK\n")
}

# ---------------------------------------------------------------------- main --
main_mlp <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  if ("--selftest" %in% a) { selftest(); return(selftest_mlp()) }
  arg <- function(k, def) { i <- match(k, a); if (is.na(i)) def else a[i + 1] }
  outdir <- arg("--out", file.path(PCA24, "out", "meanlogp"))
  folds <- as.integer(arg("--folds", 10)); reps <- as.integer(arg("--reps", 5)); seed <- as.integer(arg("--seed", 1))
  dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
  sink(file.path(outdir, "log.txt"), split = TRUE)
  cat("pca24_meanlogp.R  ", format(Sys.time()), "  folds", folds, " reps", reps, " seed", seed, "\nrepository:", REPO, "\n\n")
  selftest(); selftest_mlp()
  src <- read_sources(); meta <- build_meta(); iso <- poly <- adj <- list(); det <- list()
  for (m in names(ROWS)) {
    row <- ROWS[[m]]; cat("\n==", row, "\n"); D <- extract_dirs(source_files(src[src$name == row, ]), meta); cat(D$log, sep = "\n")
    o <- order(D$meta$key, method = "radix"); v <- D$meta[o, ]; L <- D$l2r[o, , drop = FALSE]; R <- D$r2l[o, , drop = FALSE]
    cz <- v$category == "causal"; colnames(L) <- colnames(R) <- PT$labels
    Q <- list(mean = (L + R) / 2, l2r = L, sigma = L - R)
    dM <- list(v = v, X = Q$mean, cz = cz); dL <- list(v = v, X = Q$l2r, cz = cz)
    iso[[m]] <- rbind(iso_rows(paste0("mean_", m), dM, folds, reps, seed), iso_rows(paste0("l2r_", m), dL, folds, reps, seed))
    poly[[m]] <- poly_rows(paste0("mean_", m), dM)
    det[[m]] <- detail_rows(paste0("mean_", m), dM, folds, reps, seed, meta)
    adj[[m]] <- do.call(rbind, lapply(names(Q), function(q) adjacency_rows(m, q, Q[[q]], v, cz)))
  }
  iso <- do.call(rbind, iso); poly <- do.call(rbind, poly); adj <- do.call(rbind, adj)
  get <- function(k) do.call(rbind, lapply(det, `[[`, k))
  sa <- get("sa"); ho <- get("ho"); se <- get("se"); lc <- get("lc"); words <- get("words"); tab <- get("tab")
  # detail_rows orders the generators by the locale's collation; put the rows in byte order instead
  se <- se[order(se$source, se$effect, se$group, se$sentence, method = "radix"), ]; rownames(se) <- NULL
  for (x in list(list(iso, "isotypic.tsv"), list(poly, "poly_coef.tsv"), list(sa, "sym_anti.tsv"), list(ho, "holdout.tsv"),
                 list(se, "sentence_effects.tsv"), list(lc, "length_control.tsv"), list(words, "sentence_words.tsv"),
                 list(tab, "first_order_tables.tsv"), list(adj, "adjacency.tsv"))) write_tsv(round_df(x[[1]]), file.path(outdir, x[[2]]))
  op <- options(width = 220, digits = 3)
  cat("\n== 1. S_4 components of M (and of L alone): share of d, LDA within / without (CV AUC) ==\n")
  for (s in unique(iso$source)) { r <- iso[iso$source == s, ]
    cat(sprintf("\n%-16s n=%d (causal %d)  full LDA dim %d: D %.3f  AUC in %.3f  cv %.3f\n", s, r$n[1], r$n_causal[1], r$full_dim[1], r$full_D[1], r$full_AUC_in[1], r$full_AUC_cv[1]))
    pr(r[, c("component", "dim", "var_share", "d_share", "only_dim", "only_D", "only_AUC_cv", "without_D", "without_AUC_cv")]) }
  cat("\n== 2. first-order coefficients of M, causal - non-causal: t (share of the difference) ==\n")
  for (s in unique(poly$source)) for (cs in unique(poly$corpus_set[poly$source == s])) {
    r <- poly[poly$source == s & poly$corpus_set == cs, ]
    M <- matrix(sprintf("%+5.1f (%2.0f%%)", r$t, 100 * r$share_of_diff), 3, 3, byrow = TRUE,
                dimnames = list(paste0("item_", colnames(QPOLY)), paste0("pos_", colnames(QPOLY))))
    cat(sprintf("\n%s [%s]\n", s, cs)); print(noquote(M)) }
  cat("\n== 3. symmetric / antisymmetric halves of M: LDA, CV AUC ==\n"); pr(sa)
  cat("\n== 4. hold-out across corpus sets (M): fitted on one set, AUC on the others (one-sided Wilcoxon) ==\n")
  pr(ho[!ho$in_sample, c("source", "subspace", "fit_on", "test_on", "AUC", "p_one_sided")])
  cat("\n== 5. sentence effects in M: ends minus middle, causal vs non-causal ==\n")
  pr(se[se$effect == "ends_minus_middle" & se$group %in% c("all", SETS), c("source", "group", "sentence", "mean_causal", "mean_noncausal", "diff", "t", "p")])
  cat("\n   first minus last:\n")
  pr(se[se$effect == "first_minus_last" & se$group %in% c("all", SETS), c("source", "group", "sentence", "diff", "t", "p")])
  cat("\n   EA ~ causal + relative length of A + corpus set (M):\n"); pr(lc)
  cat("\n== 6. adjacency regardless of direction: adjacent minus apart, causal - non-causal ==\n")
  for (q in c("mean", "sigma", "l2r")) for (pt in c("raw", "second_order")) {
    cat(sprintf("\n-- %s, %s%s\n", q, pt, if (q == "mean") "  (pre-specified)" else "  (exploratory)"))
    for (m in names(ROWS)) { r <- adj[adj$model == m & adj$quantity == q & adj$part == pt & adj$group %in% c("all", SETS), ]
      M <- sapply(c("all", SETS), function(g) sapply(c(names(PAIRS), "chain_vs_other"), function(pp) { x <- r[r$group == g & r$pair == pp, ]
        sprintf("%+.4f (t %+5.1f)", x$diff, x$t) })); cat(" ", m, "\n"); print(noquote(M)) } }
  cat("\n   chain_vs_other as a single feature: AUC (causal higher), all corpora and by corpus set:\n")
  x <- adj[adj$pair == "chain_vs_other" & adj$group %in% c("all", SETS), ]
  pr(reshape(x[, c("model", "quantity", "part", "group", "AUC")], idvar = c("model", "quantity", "part"), timevar = "group", direction = "wide"))
  cat("\n   chain_vs_other in M (raw), by generator:\n")
  pr(adj[adj$quantity == "mean" & adj$part == "raw" & adj$pair == "chain_vs_other" & grepl("^gen:", adj$group), c("model", "group", "n_causal", "n_noncausal", "diff", "t", "p")])
  options(op)
  plot_tables(tab, unique(tab$source), file.path(outdir, "first_order_tables.pdf"))
  plot_adjacency(adj, file.path(outdir, "adjacency.pdf"))
  cat("\nwritten:", paste(list.files(outdir), collapse = ", "), "\n"); sink()
}

if (sys.nframe() == 0) main_mlp()
