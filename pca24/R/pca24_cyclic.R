#!/usr/bin/env Rscript
# pca24_cyclic.R
#   The cyclic pattern of Delta: PC4 of the 24-dim PCA and the fixed cyclic contrast.
#
#   Cyclic contrast of a text: c = sum of f over the 4 rotations of the written order
#   (ABCD, BCDA, CDAB, DABC) minus the sum over their reverses (DCBA, ADCB, BADC, CBAD).
#   In the 4 rotations every sentence takes every position exactly once (a Latin square), so any
#   first-order effect (which sentence sits where) cancels; what is left are the adjacent pairs
#   AB, BC, CD, DA (3 times each) against their reverses. For Delta (antisymmetric under reversal)
#   c = 2 x (sum over the rotations), so its AUC equals that of the sum over the rotations.
#
#   Reports
#     1. every row: variance share of PC4, correlation of the PC4 loading with the cyclic pattern,
#        AUC of the PC4 score (causal vs non-causal), by corpus set; and the same for the PC that
#        matches the cyclic pattern best (oriented so that its loading correlates positively);
#     2. every row: AUC of the cyclic contrast, by corpus set, with a stratified bootstrap 95% interval
#        and a two-sided Wilcoxon p;
#     3. the autoregressive models under settings 1, 2A, 2B on the texts all three share
#        (graph-defined Claude/Gemini and ChatGPT corpora, 847 texts): cyclic-contrast AUC per setting,
#        the largest difference between settings, and for comparison the written-order midrank
#        (the earlier paper's statistic): its AUC and the non-causal median minus 0.5.
#   AUC = P(causal value > non-causal value) + ties/2.
#
#   Output (OUTDIR): pc4.tsv, cyclic_contrast.tsv, settings.tsv, settings_spread.tsv, log.txt
# Usage:  Rscript R/pca24_cyclic.R --in OUT_DIR_OF_PCA --out OUTDIR [--boot 2000] [--seed 1]
#         Rscript R/pca24_cyclic.R --selftest

get_script_dir <- function() {
  a <- commandArgs(trailingOnly = FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)])
  if (length(f)) dirname(normalizePath(f)) else getwd()
}
if (!exists("PCA24_R_DIR")) PCA24_R_DIR <- get_script_dir()
source(file.path(PCA24_R_DIR, "pca24_run.R"))           # PT, run_pca, midrank (main() is guarded)

FWD <- c("ABCD", "BCDA", "CDAB", "DABC")
REVS <- c("DCBA", "ADCB", "BADC", "CBAD")
CYC <- setNames(rep(0, 24), PT$labels); CYC[FWD] <- 1; CYC[REVS] <- -1
SETS <- c("sagawa", "ours", "chatgpt")
MODELS <- c("gpt2", "gpt2-medium", "gpt2-large", "gpt2-xl", "Qwen3-4B")
SETTINGS <- c(`1` = "delta1_", `2A` = "delta2A_", `2B` = "delta2B_")

auc_of <- function(x, cz) { r <- rank(x); n1 <- sum(cz); n0 <- sum(!cz); (sum(r[cz]) - n1 * (n1 + 1) / 2) / (n1 * n0) }
boot_ci <- function(x, cz, B, seed) {
  if (B <= 0) return(c(NA, NA))
  set.seed(seed); i1 <- which(cz); i0 <- which(!cz)
  a <- vapply(seq_len(B), function(b) { s1 <- sample(i1, replace = TRUE); s0 <- sample(i0, replace = TRUE)
    auc_of(c(x[s1], x[s0]), rep(c(TRUE, FALSE), c(length(s1), length(s0)))) }, 0)
  unname(quantile(a, c(0.025, 0.975)))
}
cyclic_contrast <- function(X) rowSums(X[, FWD, drop = FALSE]) - rowSums(X[, REVS, drop = FALSE])
read_vec <- function(indir, src) {
  v <- read.delim(gzfile(file.path(indir, src, "vectors.tsv.gz")), stringsAsFactors = FALSE, check.names = FALSE)
  v$key <- paste(v$corpus, v$category, v$index, sep = "|")
  v <- v[order(v$key, method = "radix"), ]; rownames(v) <- NULL   # texts in byte order of the key: the bootstrap draws the same texts whatever the file order
  list(v = v, X = as.matrix(v[, PT$labels]), cz = v$category == "causal")
}
by_set <- function(fun, v) setNames(lapply(c("all", SETS), function(cs) { k <- if (cs == "all") rep(TRUE, nrow(v)) else v$corpus_set == cs
  if (sum(k) == 0) NULL else fun(k) }), c("all", SETS))

pc4_rows <- function(src, d) {
  P <- run_pca(d$X); rot <- P$pca$rotation[, seq_len(P$rank), drop = FALSE]
  rc <- apply(rot, 2, cor, y = CYC); j <- which.max(abs(rc))
  x4 <- P$pca$x[, 4]; xb <- sign(rc[j]) * P$pca$x[, j]
  out <- by_set(function(k) data.frame(
    source = src, n = sum(k), n_causal = sum(k & d$cz),
    pct_PC4 = 100 * P$frac[4], cor_PC4_cyclic = unname(rc[4]), AUC_PC4 = auc_of(x4[k], d$cz[k]),
    p_PC4 = wilcox.test(x4[k & d$cz], x4[k & !d$cz])$p.value,
    best_PC = unname(j), pct_best = 100 * P$frac[j], cor_best_cyclic = unname(rc[j]), AUC_best = auc_of(xb[k], d$cz[k])), d$v)
  keep <- !vapply(out, is.null, TRUE); r <- do.call(rbind, out[keep]); r$group <- names(out)[keep]
  r[, c("source", "group", setdiff(names(r), c("source", "group")))]
}

contrast_rows <- function(src, d, B, seed) {
  c <- cyclic_contrast(d$X)
  out <- by_set(function(k) { ci <- boot_ci(c[k], d$cz[k], B, seed)
    data.frame(source = src, n = sum(k), n_causal = sum(k & d$cz), AUC = auc_of(c[k], d$cz[k]), ci_lo = ci[1], ci_hi = ci[2],
               p = wilcox.test(c[k & d$cz], c[k & !d$cz])$p.value,
               mean_causal = mean(c[k & d$cz]), mean_noncausal = mean(c[k & !d$cz])) }, d$v)
  keep <- !vapply(out, is.null, TRUE); r <- do.call(rbind, out[keep]); r$group <- names(out)[keep]; r[, c("source", "group", setdiff(names(r), c("source", "group")))]
}

settings_rows <- function(indir, B, seed) {
  sets2 <- c("ours", "chatgpt"); res <- list(); keys0 <- NULL
  for (m in MODELS) for (st in names(SETTINGS)) {
    src <- paste0(SETTINGS[[st]], m); if (!file.exists(file.path(indir, src, "vectors.tsv.gz"))) next
    d <- read_vec(indir, src); k0 <- d$v$corpus_set %in% sets2
    v <- d$v[k0, ]; X <- d$X[k0, , drop = FALSE]; cz <- d$cz[k0]; o <- order(v$key, method = "radix"); v <- v[o, ]; X <- X[o, , drop = FALSE]; cz <- cz[o]
    if (is.null(keys0)) keys0 <- v$key else if (!identical(v$key, keys0)) stop(src, ": the texts differ from the other settings")
    c <- cyclic_contrast(X); mr <- apply(X, 1, function(r) midrank(r, r[PT$ident]))
    for (cs in sets2) { k <- v$corpus_set == cs; ci <- boot_ci(c[k], cz[k], B, seed)
      res[[length(res) + 1]] <- data.frame(model = m, setting = st, source = src, group = cs, n = sum(k), n_causal = sum(k & cz),
        AUC_cyclic = auc_of(c[k], cz[k]), ci_lo = ci[1], ci_hi = ci[2],
        AUC_written_midrank = auc_of(mr[k], cz[k]), noncausal_median_midrank_minus_half = median(mr[k & !cz]) - 0.5) }
  }
  do.call(rbind, res)
}

selftest <- function() {
  P4 <- PT$perm; pos_of <- t(apply(P4, 1, function(p) match(0:3, p)))
  ok <- c(
    latin_square = all(sapply(1:4, function(i) sort(pos_of[match(FWD, PT$labels), i]) == 1:4)) &&
                   all(sapply(1:4, function(i) sort(pos_of[match(REVS, PT$labels), i]) == 1:4)),
    reverses     = all(PT$labels[PT$rev[match(FWD, PT$labels)]] == REVS))
  # a first-order (position) pattern gives a zero contrast; an adjacency pattern does not
  set.seed(2); g <- matrix(rnorm(16), 4, 4); f1 <- sapply(1:24, function(k) sum(g[cbind(1:4, pos_of[k, ])]))
  ok["position_cancels"] <- abs(sum(f1[match(FWD, PT$labels)]) - sum(f1[match(REVS, PT$labels)])) < 1e-12
  adj <- apply(P4, 1, function(p) sum(diff(p) == 1) - sum(diff(p) == -1))   # AB, BC, CD adjacent minus their reverses
  ok["adjacency_seen"] <- abs(sum(adj[match(FWD, PT$labels)]) - sum(adj[match(REVS, PT$labels)])) > 1
  # for antisymmetric f the contrast is twice the forward sum
  fa <- rnorm(24); fa <- fa - fa[PT$rev]
  ok["antisym_twice"] <- abs(cyclic_contrast(matrix(fa, 1, dimnames = list(NULL, PT$labels))) - 2 * sum(fa[match(FWD, PT$labels)])) < 1e-12
  # planted: causal texts carry the cyclic pattern plus large position effects in everyone
  n <- 500; cz <- rep(c(TRUE, FALSE), each = n / 2)
  X <- t(replicate(n, { g <- matrix(rnorm(16, sd = 0.5), 4, 4); sapply(1:24, function(k) sum(g[cbind(1:4, pos_of[k, ])])) })) + matrix(rnorm(n * 24, sd = 0.2), n, 24)
  X <- X - X[, PT$rev]; colnames(X) <- PT$labels
  X[cz, ] <- X[cz, ] + rep(0.3 * CYC, each = n / 2)
  a <- auc_of(cyclic_contrast(X), cz); ok["planted_found"] <- a > 0.8
  X0 <- X; X0[cz, ] <- X0[cz, ] - rep(0.3 * CYC, each = n / 2); a0 <- auc_of(cyclic_contrast(X0), cz)
  ok["null_near_half"] <- abs(a0 - 0.5) < 0.08
  ci <- boot_ci(cyclic_contrast(X), cz, 200, 1); ok["ci_brackets"] <- ci[1] < a && a < ci[2]
  print(ok); if (!all(ok)) quit(status = 1); cat("selftest OK\n")
}

write_tsv <- function(x, f) {                    # doubles to 10 significant digits, as in pca24_sigma_direction.R (the same table on every machine)
  x[] <- lapply(x, function(v) if (is.double(v)) signif(v, 10) else v)
  write.table(x, f, sep = "\t", quote = FALSE, row.names = FALSE)
}

main_cyc <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  if ("--selftest" %in% a) return(selftest())
  arg <- function(k, def) { i <- match(k, a); if (is.na(i)) def else a[i + 1] }
  indir <- arg("--in", file.path(PCA24, "out")); outdir <- arg("--out", file.path(indir, "cyclic"))
  B <- as.integer(arg("--boot", 2000)); seed <- as.integer(arg("--seed", 1))
  srcs <- sort(list.dirs(indir, recursive = FALSE, full.names = FALSE), method = "radix")   # C-locale order: same row order on every machine
  srcs <- srcs[file.exists(file.path(indir, srcs, "vectors.tsv.gz"))]
  dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
  sink(file.path(outdir, "log.txt"), split = TRUE)
  cat("pca24_cyclic.R  ", format(Sys.time()), "\nin:", sub(paste0(normalizePath(REPO), "/"), "", normalizePath(indir), fixed = TRUE), " bootstrap:", B, " seed:", seed, "\n")
  cat("input md5:\n"); for (s in srcs) cat(sprintf("  %s  %s/vectors.tsv.gz\n", tools::md5sum(file.path(indir, s, "vectors.tsv.gz")), s)); cat("\n")
  selftest()
  D <- setNames(lapply(srcs, read_vec, indir = indir), srcs)
  pc4 <- do.call(rbind, lapply(srcs, function(s) pc4_rows(s, D[[s]])))
  cc  <- do.call(rbind, lapply(srcs, function(s) contrast_rows(s, D[[s]], B, seed)))
  st  <- settings_rows(indir, B, seed)
  spread <- do.call(rbind, lapply(split(st, list(st$model, st$group), drop = TRUE), function(x)
    data.frame(model = x$model[1], group = x$group[1], AUC_min = min(x$AUC_cyclic), AUC_max = max(x$AUC_cyclic),
               spread = max(x$AUC_cyclic) - min(x$AUC_cyclic), settings = paste(x$setting, collapse = ","))))
  spread <- spread[order(match(spread$model, MODELS), spread$group), ]
  write_tsv(pc4, file.path(outdir, "pc4.tsv")); write_tsv(cc, file.path(outdir, "cyclic_contrast.tsv"))
  write_tsv(st, file.path(outdir, "settings.tsv")); write_tsv(spread, file.path(outdir, "settings_spread.tsv"))
  op <- options(width = 200, digits = 3)
  cat("\n== 1. PC4 and the PC that matches the cyclic pattern best (all corpora) ==\n")
  print(pc4[pc4$group == "all", c("source", "pct_PC4", "cor_PC4_cyclic", "AUC_PC4", "p_PC4", "best_PC", "pct_best", "cor_best_cyclic", "AUC_best")], row.names = FALSE)
  cat("\n   AUC of PC4 by corpus set:\n")
  print(reshape(pc4[, c("source", "group", "AUC_PC4")], idvar = "source", timevar = "group", direction = "wide"), row.names = FALSE)
  cat("\n== 2. cyclic contrast, AUC [bootstrap 95%] and Wilcoxon p ==\n")
  print(cc[, c("source", "group", "n", "AUC", "ci_lo", "ci_hi", "p")], row.names = FALSE)
  cat("\n== 3. settings 1 / 2A / 2B on the same 847 texts (graph-defined corpora) ==\n")
  print(st[, c("model", "setting", "group", "n", "AUC_cyclic", "ci_lo", "ci_hi", "AUC_written_midrank", "noncausal_median_midrank_minus_half")], row.names = FALSE)
  cat("\n   largest difference between settings (cyclic-contrast AUC):\n"); print(spread, row.names = FALSE)
  cat(sprintf("\n   over all models and both corpora: largest difference %.3f\n", max(spread$spread)))
  nm <- tapply(st$noncausal_median_midrank_minus_half, st$setting, range)
  for (s in names(nm)) cat(sprintf("   non-causal median written-order midrank - 0.5, setting %s: %+.3f to %+.3f\n", s, nm[[s]][1], nm[[s]][2]))
  options(op)
  cat("\nwritten:", paste(list.files(outdir), collapse = ", "), "\n")
  sink()
}

if (sys.nframe() == 0) main_cyc()
