#!/usr/bin/env Rscript
# pca24_sigma_direction.R
#   Where does the causal / non-causal separation sit in the 24-dim response vector, and is there
#   a regularity in it?  Written for the sigma rows; the Delta rows are run alongside for contrast.
#
#   Each text has a 24-dim vector f(pi) (sigma or Delta over the 24 orders of sentences A-D).
#   L2(S_4) splits into five isotypic components (Diaconis 1988, ch. 8):
#     [4]       1 dim  overall level (mean over the 24 orders)
#     [3,1]     9 dim  first order: which sentence sits in which position
#     [2,2]     4 dim  second order, unordered pairs of sentences in unordered pairs of positions
#     [2,1,1]   9 dim  second order, ordered pairs (beyond first order)
#     [1,1,1,1] 1 dim  parity of the order
#   Under reversal of the order (pi -> rev pi) the space splits into a symmetric and an antisymmetric
#   half (12 + 12). Delta is antisymmetric, so it lives in [3,1] (6 of 9) and [2,1,1] (6 of 9).
#   For sigma, sigma(pi) - sigma(rev pi) = Delta_l2r(pi) - Delta_r2l(pi) exactly, so the antisymmetric
#   half of sigma is (Delta_l2r - Delta_r2l)/2; the symmetric half is not fixed by any Delta.
#   The first-order part is written in an orthonormal basis  phi_ab(pi) = sum_i q_a(i) q_b(pos_pi(i)),
#   q = linear, quadratic, cubic contrasts on 1..4 (item = written position A..D, pos = position in
#   the arrangement). item_lin x pos_lin is Spearman's agreement with the written order;
#   pos_quad (ends vs middle) is reversal-symmetric, pos_lin and pos_cub are antisymmetric.
#
#   Output (OUTDIR):
#     isotypic.tsv          every row: var share, share of d = mean(causal) - mean(noncausal), LDA D and
#                           CV AUC within each component and with it removed, full LDA
#     poly_coef.tsv         detail + contrast rows: first-order coefficients, causal - noncausal, t, share
#     sym_anti.tsv          detail rows: LDA on the symmetric / antisymmetric halves (CV AUC)
#     holdout.tsv           detail rows: LDA fitted on one corpus set, AUC on the others
#     sentence_effects.tsv  detail rows: per sentence, ends-minus-middle and first-minus-last effects,
#                           causal vs non-causal, by corpus set and by generator
#     length_control.tsv    detail rows: ends-minus-middle effect of A ~ causal + relative length of A + corpus set
#     first_order_tables.tsv / .pdf, sentence_edge_effects.pdf, log.txt
#
# Usage:  Rscript R/pca24_sigma_direction.R --in DIR_WITH_SOURCE_FOLDERS --out OUTDIR
#                 [--detail sigma_LLaDA,sigma_iLLaDA,sigma_bert-base]
#                 [--contrast delta_l2r_LLaDA,delta1_Qwen3-4B] [--folds 10] [--reps 5] [--seed 1]
#         Rscript R/pca24_sigma_direction.R --selftest

get_script_dir <- function() {
  a <- commandArgs(trailingOnly = FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)])
  if (length(f)) dirname(normalizePath(f)) else getwd()
}
if (!exists("PCA24_R_DIR")) PCA24_R_DIR <- get_script_dir()
source(file.path(PCA24_R_DIR, "pca24_run.R"))           # PT, build_meta, CORPUS_SET (main() is guarded)

# ---------------------------------------------------------------- S_4 machinery --
P4 <- PT$perm                                       # P4[k, position] = sentence (0..3) at that position
compose <- function(a, b) a[b + 1]                  # (a o b)[p] = a[b[p]]
key_of  <- function(p) match(paste(p, collapse = ","), PT$keys)
cycle_type <- function(p) {
  seen <- rep(FALSE, 4); len <- integer(0)
  for (s in 0:3) if (!seen[s + 1]) { l <- 0; x <- s; while (!seen[x + 1]) { seen[x + 1] <- TRUE; x <- p[x + 1]; l <- l + 1 }; len <- c(len, l) }
  paste(sort(len, decreasing = TRUE), collapse = "")
}
# characters of S_4 by cycle type: e=1111, transposition=211, double transposition=22, 3-cycle=31, 4-cycle=4
CHAR <- rbind(`[4]`       = c(1,  1,  1,  1,  1),
              `[3,1]`     = c(3,  1, -1,  0, -1),
              `[2,2]`     = c(2,  0,  2, -1,  0),
              `[2,1,1]`   = c(3, -1, -1,  0,  1),
              `[1,1,1,1]` = c(1, -1,  1,  1, -1))
colnames(CHAR) <- c("1111", "211", "22", "31", "4")
COMP <- rownames(CHAR); DIMS <- c(1, 9, 4, 9, 1); names(DIMS) <- COMP

right_mat <- function(tau) { M <- matrix(0, 24, 24); for (k in 1:24) M[k, key_of(compose(P4[k, ], tau))] <- 1; M }
proj_iso <- function() {                            # P_lambda = (d/24) sum_tau chi(tau) R_tau
  ct <- apply(P4, 1, cycle_type); Rt <- lapply(1:24, function(t) right_mat(P4[t, ]))
  setNames(lapply(COMP, function(l) Reduce(`+`, Map(function(R, c) (CHAR[l, "1111"] / 24) * CHAR[l, c] * R, Rt, ct))), COMP)
}
basis_of <- function(P) { e <- eigen((P + t(P)) / 2, symmetric = TRUE); e$vectors[, e$values > 0.5, drop = FALSE] }
PROJ  <- proj_iso()
BASIS <- lapply(PROJ, basis_of)
REV   <- diag(24)[PT$rev, ]                          # (REV f)(pi) = f(rev pi)
P_SYM <- (diag(24) + REV) / 2; P_ANT <- (diag(24) - REV) / 2
SUB <- list(level = BASIS[["[4]"]], symmetric = basis_of(P_SYM), sym_no_level = basis_of(P_SYM - PROJ[["[4]"]]),
            antisymmetric = basis_of(P_ANT))

pos_of <- t(apply(P4, 1, function(p) match(0:3, p)))   # pos_of[k, sentence+1] = position (1..4) in order k
QPOLY <- cbind(lin = c(-3, -1, 1, 3) / sqrt(20), quad = c(1, -1, -1, 1) / 2, cub = c(-1, 3, -3, 1) / sqrt(20))
PHI <- do.call(cbind, lapply(1:3, function(a) sapply(1:3, function(b) apply(pos_of, 1, function(ps) sum(QPOLY[, a] * QPOLY[ps, b])))))
colnames(PHI) <- as.vector(t(outer(paste0("item_", colnames(QPOLY)), paste0("pos_", colnames(QPOLY)), paste, sep = ":")))
SUB$pos_quad_column <- qr.Q(qr(PHI[, grep("pos_quad", colnames(PHI))]))

first_order_table <- function(f) {                      # mean of f over the 6 orders with sentence i at position p, minus mean(f)
  M <- matrix(NA_real_, 4, 4, dimnames = list(sentence = LETTERS[1:4], position = paste0("p", 1:4)))
  for (i in 1:4) for (p in 1:4) M[i, p] <- mean(f[pos_of[, i] == p])
  M - mean(f)
}
sentence_effects_per_text <- function(X) list(
  ends_minus_middle = sapply(1:4, function(i) rowMeans(X[, pos_of[, i] %in% c(1, 4), drop = FALSE]) - rowMeans(X[, pos_of[, i] %in% c(2, 3), drop = FALSE])),
  first_minus_last  = sapply(1:4, function(i) rowMeans(X[, pos_of[, i] == 1, drop = FALSE]) - rowMeans(X[, pos_of[, i] == 4, drop = FALSE])))
cyc_vec <- function() { v <- setNames(rep(0, 24), PT$labels); v[c("ABCD", "BCDA", "CDAB", "DABC")] <- 1; v[c("DCBA", "ADCB", "BADC", "CBAD")] <- -1; v }

# ---------------------------------------------------------------- LDA helpers --
auc_of <- function(x, cz) { r <- rank(x); n1 <- sum(cz); n0 <- sum(!cz); (sum(r[cz]) - n1 * (n1 + 1) / 2) / (n1 * n0) }
# tot: total variance of the full data; directions with variance below 1e-10 * tot are treated as empty
lda_fit <- function(Z, cz, tot = NULL) {
  Z <- as.matrix(Z); mu <- colMeans(Z); s <- svd(sweep(Z, 2, mu), nu = 0)
  ref <- if (is.null(tot)) sum(s$d^2) else tot
  keep <- s$d^2 > 1e-10 * ref; if (!any(keep)) return(NULL)
  V <- s$v[, keep, drop = FALSE]; Y <- sweep(Z, 2, mu) %*% V
  y1 <- Y[cz, , drop = FALSE]; y0 <- Y[!cz, , drop = FALSE]; dd <- colMeans(y1) - colMeans(y0)
  Sw <- ((nrow(y1) - 1) * cov(y1) + (nrow(y0) - 1) * cov(y0)) / (nrow(Y) - 2)
  w <- solve(Sw, dd)
  list(mu = mu, w_full = drop(V %*% w), D = sqrt(sum(dd * w)), dim = sum(keep))
}
lda_score <- function(fit, Z) drop(sweep(as.matrix(Z), 2, fit$mu) %*% fit$w_full)   # oriented: causal higher
lda_cv_auc <- function(Z, cz, folds, reps, seed, tot) {
  set.seed(seed); a <- numeric(reps)
  for (r in seq_len(reps)) {
    fid <- integer(length(cz)); fid[cz] <- sample(rep_len(1:folds, sum(cz))); fid[!cz] <- sample(rep_len(1:folds, sum(!cz)))
    sc <- numeric(length(cz))
    for (k in 1:folds) { tr <- fid != k; f <- lda_fit(Z[tr, , drop = FALSE], cz[tr], tot); sc[!tr] <- lda_score(f, Z[!tr, , drop = FALSE]) }
    a[r] <- auc_of(sc, cz)
  }
  mean(a)
}
lda_summary <- function(Z, cz, folds, reps, seed, tot = NULL) {
  f <- lda_fit(Z, cz, tot); if (is.null(f)) return(c(dim = 0, D = NA, AUC_in = NA, AUC_cv = NA))
  c(dim = f$dim, D = f$D, AUC_in = auc_of(lda_score(f, Z), cz), AUC_cv = lda_cv_auc(Z, cz, folds, reps, seed, tot))
}
tot_var <- function(X) sum(sweep(X, 2, colMeans(X))^2)
welch <- function(a, b) { t <- t.test(a, b); c(diff = mean(a) - mean(b), lo = t$conf.int[1], hi = t$conf.int[2], t = unname(t$statistic), p = t$p.value) }
SETS <- c("sagawa", "ours", "chatgpt")
set_mask <- function(v, cs) if (cs == "all") rep(TRUE, nrow(v)) else v$corpus_set == cs

read_vectors <- function(indir, src) {
  v <- read.delim(gzfile(file.path(indir, src, "vectors.tsv.gz")), stringsAsFactors = FALSE, check.names = FALSE)
  v <- v[order(paste(v$corpus, v$category, v$index, sep = "|"), method = "radix"), ]; rownames(v) <- NULL
  # texts in byte order of corpus|category|index: the cross-validation folds hold the same texts whatever the file order
  list(v = v, X = as.matrix(v[, PT$labels]), cz = v$category == "causal")
}

# ---------------------------------------------------------------- analyses --
iso_rows <- function(src, d0, folds, reps, seed) {
  X <- d0$X; cz <- d0$cz; tot <- tot_var(X)
  d <- colMeans(X[cz, , drop = FALSE]) - colMeans(X[!cz, , drop = FALSE])
  full <- lda_summary(X, cz, folds, reps, seed, tot)
  Xc <- sweep(X, 2, colMeans(X))
  vshare <- sapply(COMP, function(l) sum((Xc %*% PROJ[[l]])^2) / tot)
  dshare <- sapply(COMP, function(l) sum((PROJ[[l]] %*% d)^2) / sum(d^2))
  per <- t(sapply(COMP, function(l) if (vshare[l] < 1e-10) c(dim = 0, D = NA, AUC_in = NA, AUC_cv = NA) else lda_summary(X %*% BASIS[[l]], cz, folds, reps, seed, tot)))
  wo  <- t(sapply(COMP, function(l) lda_summary(X %*% do.call(cbind, BASIS[setdiff(COMP, l)]), cz, folds, reps, seed, tot)))
  data.frame(source = src, n = nrow(X), n_causal = sum(cz), component = COMP, dim = DIMS,
             var_share = ifelse(vshare < 1e-10, 0, vshare), d_share = ifelse(vshare < 1e-10, 0, dshare),
             only_dim = per[, "dim"], only_D = per[, "D"], only_AUC_in = per[, "AUC_in"], only_AUC_cv = per[, "AUC_cv"],
             without_D = wo[, "D"], without_AUC_cv = wo[, "AUC_cv"],
             full_dim = full["dim"], full_D = full["D"], full_AUC_in = full["AUC_in"], full_AUC_cv = full["AUC_cv"],
             row.names = NULL, check.names = FALSE)
}

poly_rows <- function(src, d0) {
  C <- d0$X %*% PHI / 8; v <- d0$v; cz <- d0$cz
  do.call(rbind, lapply(c("all", SETS), function(cs) {
    k <- set_mask(v, cs); if (sum(k & cz) < 2) return(NULL)
    w <- t(sapply(colnames(PHI), function(j) if (sd(C[k, j]) < 1e-12) c(diff = 0, lo = 0, hi = 0, t = NA, p = NA) else welch(C[k & cz, j], C[k & !cz, j])))
    data.frame(source = src, corpus_set = cs, coefficient = colnames(PHI),
               mean_causal = colMeans(C[k & cz, , drop = FALSE]), mean_noncausal = colMeans(C[k & !cz, , drop = FALSE]),
               diff = w[, "diff"], t = w[, "t"], p = w[, "p"], share_of_diff = w[, "diff"]^2 / sum(w[, "diff"]^2),
               row.names = NULL)
  }))
}

detail_rows <- function(src, d0, folds, reps, seed, meta) {
  X <- d0$X; cz <- d0$cz; v <- d0$v; tot <- tot_var(X)
  out <- list()
  # symmetric / antisymmetric halves
  out$sa <- do.call(rbind, lapply(c("full", names(SUB)), function(s) {
    Z <- if (s == "full") X else X %*% SUB[[s]]
    r <- lda_summary(Z, cz, folds, reps, seed, tot); data.frame(source = src, subspace = s, t(r), row.names = NULL)
  }))
  # hold-out across corpus sets
  out$ho <- do.call(rbind, lapply(c("full", names(SUB)), function(s) {
    Z <- if (s == "full") X else X %*% SUB[[s]]
    do.call(rbind, lapply(c("sagawa", "ours"), function(fit_on) {
      kf <- v$corpus_set == fit_on; f <- lda_fit(Z[kf, , drop = FALSE], cz[kf]); sc <- lda_score(f, Z)
      do.call(rbind, lapply(SETS, function(cs) { k <- v$corpus_set == cs
        data.frame(source = src, subspace = s, fit_on = fit_on, test_on = cs, in_sample = cs == fit_on,
                   AUC = auc_of(sc[k], cz[k]),
                   p_one_sided = if (cs == fit_on) NA else wilcox.test(sc[k & cz], sc[k & !cz], alternative = "greater")$p.value) }))
    }))
  }))
  # sentence effects
  gens <- sort(unique(v$generator), method = "radix")       # byte order: the locale's collation differs between nodes
  groups <- c(list(all = rep(TRUE, nrow(X))), setNames(lapply(SETS, function(cs) v$corpus_set == cs), SETS),
              setNames(lapply(gens, function(g) v$generator == g), paste0("gen:", gens)))
  se <- sentence_effects_per_text(X)
  out$se <- do.call(rbind, lapply(names(se), function(kind) do.call(rbind, lapply(names(groups), function(g) {
    k <- groups[[g]]; if (sum(k & cz) < 2 || sum(k & !cz) < 2) return(NULL)
    do.call(rbind, lapply(1:4, function(i) { w <- welch(se[[kind]][k & cz, i], se[[kind]][k & !cz, i])
      data.frame(source = src, effect = kind, group = g, sentence = LETTERS[i], n_causal = sum(k & cz), n_noncausal = sum(k & !cz),
                 mean_causal = mean(se[[kind]][k & cz, i]), mean_noncausal = mean(se[[kind]][k & !cz, i]),
                 diff = w[["diff"]], ci_lo = w[["lo"]], ci_hi = w[["hi"]], t = w[["t"]], p = w[["p"]], row.names = NULL) }))
  }))))
  # length control for the ends-minus-middle effect of A
  key <- paste(v$corpus, v$category, v$index, sep = "|"); tx <- meta$text[match(key, meta$key)]
  if (anyNA(tx)) stop(src, ": ", sum(is.na(tx)), " texts not found in the corpus metadata")
  sp <- strsplit(trimws(tx), "(?<=[.!?])\\s+", perl = TRUE)
  if (!all(lengths(sp) == 4)) stop(src, ": ", sum(lengths(sp) != 4), " texts do not split into 4 sentences")
  W <- t(sapply(sp, function(s) lengths(strsplit(s, "\\s+")))); colnames(W) <- paste0("words_", LETTERS[1:4])
  dd <- data.frame(EA = se$ends_minus_middle[, 1], causal = as.numeric(cz), relA = W[, 1] / rowMeans(W), cs = factor(v$corpus_set))
  co <- coef(summary(lm(EA ~ causal + relA + cs, dd)))
  out$lc <- data.frame(source = src, term = rownames(co), co, row.names = NULL, check.names = FALSE)
  out$words <- do.call(rbind, lapply(SETS, function(cs) do.call(rbind, lapply(c(TRUE, FALSE), function(cl) { k <- v$corpus_set == cs & cz == cl
    data.frame(source = src, corpus_set = cs, class = ifelse(cl, "causal", "noncausal"), t(colMeans(W[k, ])), rel_len_A = mean(dd$relA[k]), row.names = NULL) }))))
  # first-order tables of d
  tabs <- list(); add <- function(group, what, f) { M <- first_order_table(f)
    tabs[[length(tabs) + 1]] <<- data.frame(source = src, group = group, what = what, sentence = rownames(M), M, row.names = NULL, check.names = FALSE) }
  add("all", "d (causal - noncausal)", colMeans(X[cz, ]) - colMeans(X[!cz, ]))
  add("all", "mean causal", colMeans(X[cz, ])); add("all", "mean noncausal", colMeans(X[!cz, ]))
  for (cs in SETS) { k <- v$corpus_set == cs; add(cs, "d (causal - noncausal)", colMeans(X[k & cz, ]) - colMeans(X[k & !cz, ])) }
  out$tab <- do.call(rbind, tabs)
  out
}

# every table is written with doubles rounded to 10 significant digits: matrix products differ in the
# last digits between BLAS libraries and CPUs (a table made on a compute node and on the login node of
# the cluster differed in the 15th digit), and that should not change a file's md5
round_df <- function(d) { d[] <- lapply(d, function(x) if (is.double(x)) signif(x, 10) else x); d }
write_tsv <- function(x, f) write.table(round_df(x), f, sep = "\t", quote = FALSE, row.names = FALSE)

SET_COL <- c(sagawa = "#257de0", ours = "#f47230", chatgpt = "#00b894")   # validated (dataviz validator, light)
SET_PCH <- c(sagawa = 16, ours = 17, chatgpt = 15)
SET_LAB <- c(sagawa = "Ref. [1] corpora", ours = "graph-defined (Claude/Gemini)", chatgpt = "graph-defined (ChatGPT)")

plot_edge_effects <- function(se, srcs, pdf_file) {
  pdf(pdf_file, width = 11, height = 4.4)
  op <- par(mfrow = c(1, length(srcs)), mar = c(4, 4.5, 3, 1), oma = c(2.5, 0, 1.5, 0))
  sub <- se[se$effect == "ends_minus_middle" & se$group %in% SETS & se$source %in% srcs, ]
  lim <- range(c(sub$ci_lo, sub$ci_hi))
  for (s in srcs) {
    plot(NA, xlim = c(0.5, 4.5), ylim = lim, xaxt = "n", xlab = "sentence (written position)",
         ylab = "causal - non-causal  [sigma per token]", main = s, cex.main = 1)
    abline(h = 0, col = "grey60"); axis(1, 1:4, LETTERS[1:4], tick = FALSE)
    for (j in seq_along(SETS)) { r <- sub[sub$source == s & sub$group == SETS[j], ]; x <- match(r$sentence, LETTERS) + (j - 2) * 0.18
      segments(x, r$ci_lo, x, r$ci_hi, col = SET_COL[SETS[j]], lwd = 2); points(x, r$diff, pch = SET_PCH[SETS[j]], col = SET_COL[SETS[j]], cex = 1.3) }
  }
  mtext("Placing a sentence at either end (first or last) rather than in the middle: causal minus non-causal, mean and 95% CI",
        side = 3, outer = TRUE, line = 0.2, cex = 0.85)
  par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE); plot.new()
  legend("bottom", legend = SET_LAB, col = SET_COL, pch = SET_PCH, lwd = 2, horiz = TRUE, bty = "n", cex = 0.9)
  par(op); invisible(dev.off())
}

plot_tables <- function(tab, srcs, pdf_file) {
  pdf(pdf_file, width = 13, height = 3.6 * length(srcs))
  op <- par(mfrow = c(length(srcs), 4), mar = c(3.5, 3.5, 3, 1))
  pal <- colorRampPalette(c("#2166ac", "#f7f7f7", "#b2182b"))(101)
  for (s in srcs) for (g in c("all", SETS)) {
    sub <- tab[tab$source == s & tab$group == g & tab$what == "d (causal - noncausal)", ]
    M <- as.matrix(sub[, paste0("p", 1:4)]); rownames(M) <- sub$sentence; lim <- max(abs(M))
    image(1:4, 1:4, t(M[4:1, ]), col = pal, zlim = c(-lim, lim), axes = FALSE, xlab = "", ylab = "")
    axis(1, 1:4, paste("position", 1:4), tick = FALSE, cex.axis = 0.8); axis(2, 1:4, rev(rownames(M)), las = 1, tick = FALSE)
    for (i in 1:4) for (p in 1:4) text(p, 5 - i, sprintf("%+.4f", M[i, p]), cex = 0.8)
    title(sprintf("%s  [%s]\nfirst-order table of d = causal - non-causal", s, g), cex.main = 0.85)
  }
  par(op); invisible(dev.off())
}

selftest <- function() {
  I <- diag(24); ok <- c(
    sum_is_identity = max(abs(Reduce(`+`, PROJ) - I)) < 1e-10,
    idempotent      = all(sapply(PROJ, function(P) max(abs(P %*% P - P)) < 1e-10)),
    symmetric       = all(sapply(PROJ, function(P) max(abs(P - t(P))) < 1e-10)),
    ranks           = all(sapply(BASIS, ncol) == DIMS),
    sym_anti_dims   = ncol(SUB$symmetric) == 12 && ncol(SUB$antisymmetric) == 12 && ncol(SUB$sym_no_level) == 11)
  Ind <- do.call(cbind, lapply(1:4, function(i) sapply(1:4, function(p) as.numeric(pos_of[, i] == p))))
  Q <- qr.Q(qr(Ind))[, 1:qr(Ind)$rank]
  ok["first_order_span"] <- max(abs(Q %*% t(Q) - PROJ[["[4]"]] - PROJ[["[3,1]"]])) < 1e-10
  ok["phi_orthonormal"]  <- max(abs(crossprod(PHI) - 8 * diag(9))) < 1e-10 && max(abs(PHI %*% t(PHI) / 8 - PROJ[["[3,1]"]])) < 1e-10
  Pq <- PHI[, grep("pos_quad", colnames(PHI))]
  ok["pos_quad_symmetric"] <- max(abs(REV %*% Pq - Pq)) < 1e-10
  sp <- apply(P4, 1, function(p) cor(0:3, match(0:3, p) - 1))           # Spearman with the written order
  ok["linlin_is_spearman"] <- abs(cor(sp, PHI[, "item_lin:pos_lin"]) - 1) < 1e-10
  cy <- cyc_vec(); ok["cyclic_in_211"] <- abs(sum((PROJ[["[2,1,1]"]] %*% cy)^2) - sum(cy^2)) < 1e-10
  set.seed(3); f <- rnorm(24); fa <- f - f[PT$rev]
  ok["antisym_support"] <- all(sapply(c("[4]", "[2,2]", "[1,1,1,1]"), function(l) max(abs(PROJ[[l]] %*% fa)) < 1e-10))
  ok["antisym_no_edge"]  <- max(abs(sentence_effects_per_text(matrix(fa, 1))$ends_minus_middle)) < 1e-12
  sg <- apply(P4, 1, function(p) { s <- 1; for (a in 1:3) for (b in (a + 1):4) if (p[a] > p[b]) s <- -s; s })
  ok["parity_is_sign"] <- max(abs(PROJ[["[1,1,1,1]"]] - outer(sg, sg) / 24)) < 1e-10
  # planted: causal texts lower when sentence A is at either end; recovered by the table, the share and the edge effect
  set.seed(5); n <- 600; cz <- rep(c(TRUE, FALSE), each = n / 2)
  X <- matrix(rnorm(n * 24, sd = 0.2), n, 24) + outer(rnorm(n), rep(1, 24))
  X[cz, ] <- X[cz, ] - rep(0.1 * (pos_of[, 1] %in% c(1, 4)), each = n / 2)
  d <- colMeans(X[cz, ]) - colMeans(X[!cz, ]); M <- first_order_table(d)
  ok["planted_table"]  <- all(M["A", c("p1", "p4")] < 0) && all(M["A", c("p2", "p3")] > 0)
  ok["planted_in_31"]  <- sum((PROJ[["[3,1]"]] %*% d)^2) / sum((d - mean(d))^2) > 0.9
  e <- sentence_effects_per_text(X)$ends_minus_middle
  # the four ends-minus-middle effects sum to zero in every text, so -0.1 on A shows as +0.1/3 on each of B, C, D
  de <- colMeans(e[cz, ]) - colMeans(e[!cz, ])
  ok["edge_sum_zero"]  <- max(abs(rowSums(e))) < 1e-12
  ok["planted_edge"]   <- t.test(e[cz, 1], e[!cz, 1])$statistic < -5 && abs(de[1] + 0.1) < 0.03 && all(abs(de[2:4] - 0.1 / 3) < 0.03)
  ok["planted_sym"]    <- lda_summary(X %*% SUB$sym_no_level, cz, 5, 1, 1)["AUC_cv"] > lda_summary(X %*% SUB$antisymmetric, cz, 5, 1, 1)["AUC_cv"] + 0.1
  print(ok); if (!all(ok)) quit(status = 1); cat("selftest OK\n")
}

pr <- function(x, ...) print(x, row.names = FALSE, ...)

main_dir <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  if ("--selftest" %in% a) return(selftest())
  arg <- function(k, def) { i <- match(k, a); if (is.na(i)) def else a[i + 1] }
  indir <- arg("--in", "out"); outdir <- arg("--out", file.path(indir, "sigma_direction"))
  folds <- as.integer(arg("--folds", 10)); reps <- as.integer(arg("--reps", 5)); seed <- as.integer(arg("--seed", 1))
  detail   <- strsplit(arg("--detail", "sigma_LLaDA,sigma_iLLaDA,sigma_bert-base"), ",")[[1]]
  contrast <- strsplit(arg("--contrast", "delta_l2r_LLaDA,delta1_Qwen3-4B"), ",")[[1]]
  srcs <- sort(list.dirs(indir, recursive = FALSE, full.names = FALSE), method = "radix")
  srcs <- srcs[file.exists(file.path(indir, srcs, "vectors.tsv.gz"))]
  srcs <- c(intersect(detail, srcs), setdiff(srcs, detail))
  dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
  sink(file.path(outdir, "log.txt"), split = TRUE)
  cat("pca24_sigma_direction.R  ", format(Sys.time()), "\nin:", sub(paste0(normalizePath(REPO), "/"), "", normalizePath(indir), fixed = TRUE), " folds:", folds, " reps:", reps, " seed:", seed, "\n")
  cat("input md5:\n"); for (s in srcs) cat(sprintf("  %s  %s/vectors.tsv.gz\n", tools::md5sum(file.path(indir, s, "vectors.tsv.gz")), s)); cat("\n")
  selftest()
  meta <- build_meta()
  D0 <- setNames(lapply(srcs, read_vectors, indir = indir), srcs)
  iso  <- do.call(rbind, lapply(srcs, function(s) iso_rows(s, D0[[s]], folds, reps, seed)))
  poly <- do.call(rbind, lapply(intersect(c(detail, contrast), srcs), function(s) poly_rows(s, D0[[s]])))
  dsrc <- intersect(detail, srcs)
  det  <- setNames(lapply(dsrc, function(s) detail_rows(s, D0[[s]], folds, reps, seed, meta)), dsrc)
  get <- function(k) do.call(rbind, lapply(det, `[[`, k))
  sa <- get("sa"); ho <- get("ho"); se <- get("se"); lc <- get("lc"); words <- get("words"); tab <- get("tab")
  write_tsv(iso, file.path(outdir, "isotypic.tsv")); write_tsv(poly, file.path(outdir, "poly_coef.tsv"))
  write_tsv(sa, file.path(outdir, "sym_anti.tsv")); write_tsv(ho, file.path(outdir, "holdout.tsv"))
  write_tsv(se, file.path(outdir, "sentence_effects.tsv")); write_tsv(lc, file.path(outdir, "length_control.tsv"))
  write_tsv(words, file.path(outdir, "sentence_words.tsv")); write_tsv(tab, file.path(outdir, "first_order_tables.tsv"))
  op <- options(width = 220, digits = 3)

  cat("\n== 1. isotypic components: share of d, and LDA within / without each component ==\n")
  for (s in srcs) { r <- iso[iso$source == s, ]
    cat(sprintf("\n%-20s n=%d (causal %d)  full LDA dim %d: D %.3f  AUC in %.3f  cv %.3f\n", s, r$n[1], r$n_causal[1], r$full_dim[1], r$full_D[1], r$full_AUC_in[1], r$full_AUC_cv[1]))
    pr(r[, c("component", "dim", "var_share", "d_share", "only_dim", "only_D", "only_AUC_cv", "without_D", "without_AUC_cv")]) }

  cat("\n== 2. first-order coefficients, causal - non-causal: t (share of the difference) ==\n")
  for (s in unique(poly$source)) for (cs in unique(poly$corpus_set[poly$source == s])) {
    r <- poly[poly$source == s & poly$corpus_set == cs, ]
    M <- matrix(sprintf("%+5.1f (%2.0f%%)", r$t, 100 * r$share_of_diff), 3, 3, byrow = TRUE,
                dimnames = list(paste0("item_", colnames(QPOLY)), paste0("pos_", colnames(QPOLY))))
    cat(sprintf("\n%s [%s]\n", s, cs)); print(noquote(M)) }

  cat("\n== 3. symmetric / antisymmetric halves (sigma rows): LDA, CV AUC ==\n"); pr(sa)
  cat("\n== 4. hold-out across corpus sets: LDA fitted on one set, AUC on the others (one-sided Wilcoxon) ==\n")
  pr(ho[!ho$in_sample, c("source", "subspace", "fit_on", "test_on", "AUC", "p_one_sided")])
  cat("\n== 5. sentence effects: ends (first or last) minus middle, causal vs non-causal ==\n")
  pr(se[se$effect == "ends_minus_middle" & se$group %in% c("all", SETS), c("source", "group", "sentence", "mean_causal", "mean_noncausal", "diff", "t", "p")])
  cat("\n   same, sentence A by generator:\n")
  pr(se[se$effect == "ends_minus_middle" & grepl("^gen:", se$group) & se$sentence == "A", c("source", "group", "n_causal", "n_noncausal", "diff", "t", "p")])
  cat("\n   first minus last, causal vs non-causal:\n")
  pr(se[se$effect == "first_minus_last" & se$group %in% c("all", SETS), c("source", "group", "sentence", "diff", "t", "p")])
  cat("\n== 6. sentence length (words) and the ends-minus-middle effect of A ==\n"); pr(words[words$source == dsrc[1], -1])
  cat("\n   EA ~ causal + relative length of A + corpus set:\n"); pr(lc)
  options(op)
  plot_tables(tab, dsrc, file.path(outdir, "first_order_tables.pdf"))
  plot_edge_effects(se, dsrc, file.path(outdir, "sentence_edge_effects.pdf"))
  cat("\nwritten:", paste(list.files(outdir), collapse = ", "), "\n")
  sink()
}

if (sys.nframe() == 0) main_dir()
