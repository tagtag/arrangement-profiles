#!/usr/bin/env Rscript
# =============================================================================
# pca24_cyclic_dirs.R -- the cyclic pattern of Delta in the two assembly
# directions of the masked models, and why sigma does not show it
#
# The cyclic contrast c = sum over ABCD, BCDA, CDAB, DABC - sum over their
# reverses DCBA, ADCB, BADC, CBAD (as in pca24_cyclic.R) is antisymmetric under
# reversal, so it lies in the antisymmetric half of sigma.  That half is
#     sigma(pi) - sigma(rev pi) = Delta_l2r(pi) - Delta_r2l(pi),
# the difference of the two directions.  Here c is computed separately from
#     log P_l2r / T,  log P_r2l / T,  sigma = their difference,
#     mean = (log P_l2r + log P_r2l) / (2 T)
# for the stored sigma runs (sources.tsv rows sigma_LLaDA, sigma_iLLaDA,
# sigma_bert-base; the same values as pca24_sigma_l2r_r2l.R reads), and its
# causal vs non-causal AUC is reported with a bootstrap 95% CI (stratified,
# B = 2000, seed 1, as in pca24_cyclic.R) and the Wilcoxon p.  Also the paired
# bootstrap CI of AUC(mean) - AUC(l2r) (same resamples).  Texts are put in a
# fixed order (corpus|category|index, byte order) before resampling, so the
# CIs do not depend on the locale's file order.
# No new model computation.
#
# Output (--out, default pca24/out/cyclic_dirs): cyclic_by_direction.tsv,
#   mean_vs_l2r.tsv, log.txt
# usage: Rscript R/pca24_cyclic_dirs.R [--out DIR] [--B 2000]
#        Rscript R/pca24_cyclic_dirs.R --selftest
# =============================================================================

get_script_dir <- function() {
  a <- commandArgs(trailingOnly = FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)])
  if (length(f)) dirname(normalizePath(f)) else getwd()
}
if (!exists("PCA24_R_DIR")) PCA24_R_DIR <- get_script_dir()
source(file.path(PCA24_R_DIR, "pca24_sigma_l2r_r2l.R"))   # extract_dirs, read_sources, source_files, build_meta, SETS, PT, write_tsv

FWD <- c("ABCD", "BCDA", "CDAB", "DABC"); REVS <- c("DCBA", "ADCB", "BADC", "CBAD")
ROWS <- c("sigma_LLaDA", "sigma_iLLaDA", "sigma_bert-base")
QUANT <- c("l2r", "r2l", "sigma", "mean")
auc_of <- function(x, cz) { r <- rank(x); n1 <- sum(cz); n0 <- sum(!cz); (sum(r[cz]) - n1 * (n1 + 1) / 2) / (n1 * n0) }
cyclic_contrast <- function(X) rowSums(X[, FWD, drop = FALSE]) - rowSums(X[, REVS, drop = FALSE])
quantities <- function(D) list(l2r = D$l2r, r2l = D$r2l, sigma = D$l2r - D$r2l, mean = (D$l2r + D$r2l) / 2)

# stratified bootstrap: AUC of every column of C on the same resamples
boot_auc <- function(C, cz, B, seed) {
  set.seed(seed); i1 <- which(cz); i0 <- which(!cz); lab <- rep(c(TRUE, FALSE), c(length(i1), length(i0)))
  t(vapply(seq_len(B), function(b) { s <- c(sample(i1, replace = TRUE), sample(i0, replace = TRUE))
    apply(C[s, , drop = FALSE], 2, auc_of, cz = lab) }, numeric(ncol(C))))
}

direction_rows <- function(row, D, B, seed) {
  cz <- D$meta$category == "causal"; C <- sapply(quantities(D), cyclic_contrast)
  groups <- c(list(all = rep(TRUE, nrow(C))), setNames(lapply(SETS, function(s) D$meta$corpus_set == s), SETS))
  tab <- list(); dif <- list()
  for (g in names(groups)) { k <- groups[[g]]; bt <- boot_auc(C[k, ], cz[k], B, seed)
    for (q in QUANT) { x <- C[k, q]; ci <- quantile(bt[, q], c(0.025, 0.975))
      tab[[length(tab) + 1]] <- data.frame(source = row, group = g, quantity = q, n = sum(k), n_causal = sum(k & cz),
        AUC = auc_of(x, cz[k]), ci_lo = ci[[1]], ci_hi = ci[[2]], p = wilcox.test(x[cz[k]], x[!cz[k]])$p.value,
        mean_causal = mean(x[cz[k]]), mean_noncausal = mean(x[!cz[k]])) }
    d <- bt[, "mean"] - bt[, "l2r"]; dq <- quantile(d, c(0.025, 0.975))
    dif[[length(dif) + 1]] <- data.frame(source = row, group = g, AUC_mean = auc_of(C[k, "mean"], cz[k]), AUC_l2r = auc_of(C[k, "l2r"], cz[k]),
      diff = auc_of(C[k, "mean"], cz[k]) - auc_of(C[k, "l2r"], cz[k]), ci_lo = dq[[1]], ci_hi = dq[[2]])
  }
  list(tab = do.call(rbind, tab), dif = do.call(rbind, dif))
}

# ------------------------------------------------------------------ selftest --
selftest_cd <- function() {
  set.seed(2); n <- 600; cz <- rep(c(TRUE, FALSE), each = n / 2)
  CYC <- setNames(rep(0, 24), PT$labels); CYC[FWD] <- 1; CYC[REVS] <- -1
  shared <- matrix(rnorm(n * 24, 0, 1), n, 24); shared[cz, ] <- shared[cz, ] + rep(0.5 * CYC, each = n / 2)
  l2r <- shared + matrix(rnorm(n * 24, 0, 1.5), n, 24); r2l <- shared + matrix(rnorm(n * 24, 0, 1.5), n, 24)
  colnames(l2r) <- colnames(r2l) <- PT$labels
  D <- list(meta = data.frame(category = ifelse(cz, "causal", "noncausal"), corpus_set = rep(SETS, length.out = n)), l2r = l2r, r2l = r2l)
  R <- direction_rows("t", D, 200, 1); a <- R$tab[R$tab$group == "all", ]; g <- function(q) a$AUC[a$quantity == q]
  ok <- c(contrast_antisym = all(abs(cyclic_contrast(rbind(CYC)) - 8) < 1e-12),
          shared_found     = g("l2r") > 0.65 && g("r2l") > 0.65,
          cancels_in_sigma = abs(g("sigma") - 0.5) < 0.06,
          mean_better      = g("mean") > max(g("l2r"), g("r2l")) && R$dif$ci_lo[R$dif$group == "all"] > 0,
          ci_brackets      = all(a$ci_lo <= a$AUC & a$AUC <= a$ci_hi))
  print(ok); if (!all(ok)) quit(status = 1); cat("selftest OK\n")
}

# ---------------------------------------------------------------------- main --
main_cd <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  if ("--selftest" %in% a) return(selftest_cd())
  arg <- function(k, def) { i <- match(k, a); if (is.na(i)) def else a[i + 1] }
  outdir <- arg("--out", file.path(PCA24, "out", "cyclic_dirs")); B <- as.integer(arg("--B", "2000"))
  dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
  sink(file.path(outdir, "log.txt"), split = TRUE)
  cat("pca24_cyclic_dirs.R  ", format(Sys.time()), "  B", B, "\nrepository:", REPO, "\n\n"); selftest_cd()
  src <- read_sources(); meta <- build_meta(); tabs <- list(); difs <- list()
  for (row in ROWS) {
    cat("\n==", row, "\n"); D <- extract_dirs(source_files(src[src$name == row, ]), meta); cat(D$log, sep = "\n")
    o <- order(D$meta$key, method = "radix")      # same row order on every machine (the bootstrap resamples rows)
    D$meta <- D$meta[o, ]; D$l2r <- D$l2r[o, , drop = FALSE]; D$r2l <- D$r2l[o, , drop = FALSE]
    R <- direction_rows(row, D, B, 1); tabs[[row]] <- R$tab; difs[[row]] <- R$dif
  }
  tab <- do.call(rbind, tabs); dif <- do.call(rbind, difs)
  write_tsv(tab, file.path(outdir, "cyclic_by_direction.tsv")); write_tsv(dif, file.path(outdir, "mean_vs_l2r.tsv"))
  op <- options(width = 200)
  cat("\n== cyclic contrast, causal vs non-causal: AUC [95% CI]\n")
  for (row in ROWS) { cat("\n", row, "\n")
    M <- sapply(c("all", SETS), function(g) sapply(QUANT, function(q) { x <- tab[tab$source == row & tab$group == g & tab$quantity == q, ]
      sprintf("%.3f [%.3f, %.3f]", x$AUC, x$ci_lo, x$ci_hi) })); print(noquote(M)) }
  cat("\n== mean of the cyclic contrast (per token), causal / non-causal, all corpora\n")
  pr(tab[tab$group == "all", c("source", "quantity", "mean_causal", "mean_noncausal", "p")])
  cat("\n== AUC(mean of the two directions) - AUC(l2r), paired bootstrap 95% CI\n"); pr(dif)
  options(op); cat("\nwritten: cyclic_by_direction.tsv, mean_vs_l2r.tsv, log.txt\n"); sink()
}

if (sys.nframe() == 0) main_cd()
