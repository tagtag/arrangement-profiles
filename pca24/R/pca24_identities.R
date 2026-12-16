#!/usr/bin/env Rscript
# =============================================================================
# pca24_identities.R -- the identities of the decomposition (claims C1 and C2 of
# paper/outline.md), checked as algebra and on the stored values of the three
# masked language models.
#
# C1  The 48 values of a masked language model, l_l2r(pi) and l_r2l(pi) over the 24
#     arrangements, split by exchanging the two unmasking orders into m = (l_l2r + l_r2l)/2
#     and sigma = l_l2r - l_r2l, and each of these by reversal (pi -> pibar) into a symmetric
#     and an antisymmetric half.  The four parts m^s, m^a, sigma^s, sigma^a are 12-dimensional
#     subspaces of the 48-dimensional space, mutually orthogonal, and together they give back
#     the 48 values.
# C2  Delta_omega(pi) = l_omega(pi) - l_omega(pibar) = 2 l_omega^a(pi).  Hence
#     m^a = (Delta_l2r + Delta_r2l)/4 and sigma^a = (Delta_l2r - Delta_r2l)/2, and m^s and
#     sigma^s lie in the kernel of the map (l_l2r, l_r2l) -> (Delta_l2r, Delta_r2l): no Delta
#     determines them.  The MLM Delta_block of the previous paper is Delta_l2r.
#
# 1. Algebra (no data): with R the 24 x 24 reversal matrix, S = (I + R)/2, A = (I - R)/2, and
#    E the exchange of the two halves of the 48-dimensional vector (l_l2r, l_r2l), the four
#    projectors are (I + E)/2 S2, (I + E)/2 A2, (I - E)/2 S2, (I - E)/2 A2 (S2, A2: S and A on
#    both halves).  Checked: trace 12 each, symmetric, idempotent, products zero, sum the
#    identity; the map to (Delta_l2r, Delta_r2l), 2 A on both halves, has rank 24 and is zero
#    on the two symmetric parts.  Also (Section 4, claim D3): for each of the 23 arrangements
#    pi other than ABCD, the weight e_ABCD - e_pi of the single-shuffle difference
#    f(ABCD) - f(pi) has a first-order component (V_(3,1)) and a second-order component
#    (V_(2,2) + V_(2,1,1)).
# 2. Data: every text of the sigma rows of sources.tsv (the stored ll_l2r and ll_r2l of
#    block_sigma_fb.py, read by extract_dirs of pca24_sigma_l2r_r2l.R, per token): the 48
#    values rebuilt from the four parts; m^a against (Delta_l2r + Delta_r2l)/4; sigma^a against
#    (Delta_l2r - Delta_r2l)/2; Delta_l2r against the PCA input of the delta_l2r rows
#    (out/delta_l2r_<model>/vectors.tsv.gz, written by pca24_run.R from the same files the way
#    the previous paper computed the MLM Delta_block), text by text.
#
# Outputs (--out, default out/identities): identities.tsv (check, part, source, n, value,
# limit, ok) and log.txt.  Exit status 1 if a check fails.
#
# Usage:  Rscript R/pca24_identities.R [--pca out] [--out out/identities]
#         Rscript R/pca24_identities.R --selftest
# =============================================================================

get_script_dir <- function() {
  a <- commandArgs(trailingOnly = FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)])
  if (length(f)) dirname(normalizePath(f)) else getwd()
}
if (!exists("PCA24_R_DIR")) PCA24_R_DIR <- get_script_dir()
source(file.path(PCA24_R_DIR, "pca24_sigma_l2r_r2l.R"))   # extract_dirs, read_sources, source_files, build_meta, PT, write_tsv

ROWS <- c(LLaDA = "sigma_LLaDA", iLLaDA = "sigma_iLLaDA", `bert-base` = "sigma_bert-base")
LIM_ALGEBRA <- 1e-12; LIM_DATA <- 1e-10; LIM_PCA <- 1e-8     # the PCA input is written to 10 significant digits

# ------------------------------------------------------------------ algebra --
projectors <- function() {
  n <- 24; I <- diag(n); Rm <- I[PT$rev, ]                    # (Rm %*% x)[i] = x[rev[i]]
  S <- (I + Rm) / 2; A <- (I - Rm) / 2; Z <- matrix(0, n, n)
  bd <- function(X) rbind(cbind(X, Z), cbind(Z, X))
  I48 <- diag(2 * n); E <- rbind(cbind(Z, I), cbind(I, Z))
  Mn <- (I48 + E) / 2; Df <- (I48 - E) / 2
  list(P = list(m_s = Mn %*% bd(S), m_a = Mn %*% bd(A), sigma_s = Df %*% bd(S), sigma_a = Df %*% bd(A)),
       Delta = bd(2 * A), I48 = I48)
}

# weights of the consecutive-pair contrast kappa(f) = <kappa_weights(), f> (Section 2.6)
kappa_weights <- function() {
  th <- function(i, j) ifelse(abs(pos_of[, i] - pos_of[, j]) == 1, 1 / 12, -1 / 12)   # theta_ij: adjacent minus not adjacent
  (th(1, 2) + th(2, 3) + th(3, 4)) / 3 - (th(1, 3) + th(2, 4) + th(1, 4)) / 3
}

# number of arrangements pi other than ABCD whose weight e_ABCD - e_pi (the difference f(ABCD) - f(pi) used by one
# shuffle) has a nonzero first-order component and a nonzero second-order component (Section 4)
mixed_shuffles <- function(P = PROJ) {
  w <- as.numeric(PT$labels == "ABCD"); P2 <- P[["[2,2]"]] + P[["[2,1,1]"]]
  sum(sapply(which(w == 0), function(j) { e <- w; e[j] <- -1
    sum((P[["[3,1]"]] %*% e)^2) > LIM_ALGEBRA && sum((P2 %*% e)^2) > LIM_ALGEBRA }))
}

algebra_rows <- function() {
  pj <- projectors(); P <- pj$P; nm <- names(P); out <- list()
  add <- function(check, part, value, limit, ok) out[[length(out) + 1]] <<- data.frame(check = check, part = part, source = "-", n = NA_integer_, value = value, limit = limit, ok = ok)
  for (p in nm) {
    add("dimension", p, sum(diag(P[[p]])), 12, abs(sum(diag(P[[p]])) - 12) < LIM_ALGEBRA)
    d <- max(abs(P[[p]] - t(P[[p]])), abs(P[[p]] %*% P[[p]] - P[[p]])); add("symmetric and idempotent", p, d, LIM_ALGEBRA, d < LIM_ALGEBRA)
  }
  d <- 0; for (i in seq_along(nm)) for (j in seq_along(nm)) if (i < j) d <- max(d, abs(P[[i]] %*% P[[j]]))
  add("products of two different parts", "all", d, LIM_ALGEBRA, d < LIM_ALGEBRA)
  d <- max(abs(Reduce(`+`, P) - pj$I48)); add("sum of the four parts minus the identity", "all", d, LIM_ALGEBRA, d < LIM_ALGEBRA)
  r <- qr(pj$Delta)$rank; add("rank of the map to (Delta_l2r, Delta_r2l)", "all", r, 24, r == 24)
  d <- max(abs(pj$Delta %*% (P$m_s + P$sigma_s))); add("map to (Delta_l2r, Delta_r2l) on the symmetric parts", "m_s+sigma_s", d, LIM_ALGEBRA, d < LIM_ALGEBRA)
  d <- max(abs(pj$Delta %*% (P$m_a + P$sigma_a) - pj$Delta)); add("map to (Delta_l2r, Delta_r2l) on the antisymmetric parts minus the map", "m_a+sigma_a", d, LIM_ALGEBRA, d < LIM_ALGEBRA)
  # kappa(f) = (4/9) c_22(f) + kappa(P_(2,2) f): the first-order part of the weights is phi_22 / 18, and c_22 = <f, phi_22> / 8
  kw <- kappa_weights(); d <- max(abs(kw - PHI[, "item_quad:pos_quad"] / 18 - PROJ[["[2,2]"]] %*% kw))
  add("consecutive-pair contrast minus (4/9) c_22 minus its second-order part", "kappa", d, LIM_ALGEBRA, d < LIM_ALGEBRA)
  # one shuffle: f(ABCD) - f(pi) = <e_ABCD - e_pi, f>; count the 23 arrangements pi other than ABCD for which this weight
  # has both a first-order component (V_(3,1)) and a second-order component (V_(2,2) + V_(2,1,1))
  n <- mixed_shuffles(); add("arrangements other than ABCD whose single-shuffle weight has a first-order and a second-order component", "shuffle", n, 23, n == 23)
  do.call(rbind, out)
}

# --------------------------------------------------------------------- data --
sym  <- function(X) (X + X[, PT$rev, drop = FALSE]) / 2
anti <- function(X) (X - X[, PT$rev, drop = FALSE]) / 2

data_rows <- function(src_name, L, Rr, keys, pca_file) {
  m <- (L + Rr) / 2; sg <- L - Rr
  ms <- sym(m); ma <- anti(m); ss <- sym(sg); sa <- anti(sg)
  Dl <- L - L[, PT$rev, drop = FALSE]; Dr <- Rr - Rr[, PT$rev, drop = FALSE]
  n <- nrow(L); out <- list()
  add <- function(check, part, value, limit) out[[length(out) + 1]] <<- data.frame(check = check, part = part, source = src_name, n = n, value = value, limit = limit, ok = value < limit)
  add("48 values rebuilt from the four parts", "all", max(abs(L - (ms + ma + (ss + sa) / 2)), abs(Rr - (ms + ma - (ss + sa) / 2))), LIM_DATA)
  parts <- list(cbind(ms, ms), cbind(ma, ma), cbind(ss, -ss) / 2, cbind(sa, -sa) / 2)   # the four parts as 48-dimensional vectors (l_l2r, l_r2l)
  ip <- 0; for (i in 1:3) for (j in (i + 1):4) ip <- max(ip, abs(rowSums(parts[[i]] * parts[[j]])))
  add("inner products of the four parts of a text (48-dimensional)", "all", ip, LIM_DATA)
  add("Delta_l2r minus 2 l_l2r^a", "Delta_l2r", max(abs(Dl - 2 * anti(L))), LIM_DATA)
  add("m^a minus (Delta_l2r + Delta_r2l)/4", "m_a", max(abs(ma - (Dl + Dr) / 4)), LIM_DATA)
  add("sigma^a minus (Delta_l2r - Delta_r2l)/2", "sigma_a", max(abs(sa - (Dl - Dr) / 2)), LIM_DATA)
  if (!is.null(pca_file)) {
    v <- read.delim(gzfile(pca_file), stringsAsFactors = FALSE, check.names = FALSE)
    k <- match(keys, paste(v$corpus, v$category, v$index, sep = "|"))
    if (anyNA(k) || nrow(v) != length(keys)) stop(src_name, ": the texts of ", pca_file, " differ (", sum(is.na(k)), " missing, ", nrow(v), " vs ", length(keys), ")")
    X <- as.matrix(v[k, PT$labels])
    add("Delta_l2r minus the MLM Delta_block of the previous paper (PCA input)", "Delta_l2r", max(abs(Dl - X)), LIM_PCA)
  }
  do.call(rbind, out)
}

# ----------------------------------------------------------------- selftest --
selftest_id <- function() {
  a <- algebra_rows(); ok <- c(algebra_all_ok = all(a$ok), dims_12 = all(a$value[a$check == "dimension"] == 12))
  set.seed(9); n <- 50; L <- matrix(rnorm(n * 24), n); Rr <- matrix(rnorm(n * 24), n); keys <- sprintf("c|causal|%d", 1:n)
  f <- tempfile(fileext = ".tsv.gz"); g <- gzfile(f, "w")
  write.table(data.frame(corpus = "c", category = "causal", index = 1:n, (L - L[, PT$rev]), check.names = FALSE) |> setNames(c("corpus", "category", "index", PT$labels)), g, sep = "\t", quote = FALSE, row.names = FALSE); close(g)
  d <- data_rows("t", L, Rr, keys, f); ok["data_all_ok"] <- all(d$ok) && nrow(d) == 6
  # a planted error is seen
  g <- gzfile(f, "w"); X <- L - L[, PT$rev]; X[3, 5] <- X[3, 5] + 1e-6
  write.table(setNames(data.frame("c", "causal", 1:n, X), c("corpus", "category", "index", PT$labels)), g, sep = "\t", quote = FALSE, row.names = FALSE); close(g)
  d2 <- data_rows("t", L, Rr, keys, f); ok["pca_mismatch_seen"] <- !d2$ok[grepl("previous paper", d2$check)]
  ok["missing_text_stops"] <- inherits(try(data_rows("t", L, Rr, sprintf("c|causal|%d", 2:(n + 1)), f), silent = TRUE), "try-error")
  # the identities are not tautologies of the code: a wrong reversal breaks them
  Rbad <- PT$rev; Rbad[1:2] <- Rbad[2:1]; Pbad <- function(X) (X + X[, Rbad]) / 2
  ok["wrong_reversal_breaks"] <- max(abs(Pbad(Pbad(L)) - Pbad(L))) > 1e-6
  # the kappa split is not trivial: both parts are nonzero, and a wrong factor breaks it
  kw <- kappa_weights(); p22 <- PHI[, "item_quad:pos_quad"]
  ok["shuffle_mixed_23"] <- mixed_shuffles() == 23
  ok["shuffle_detects_missing"] <- mixed_shuffles(modifyList(PROJ, list(`[2,2]` = 0 * PROJ[["[2,2]"]], `[2,1,1]` = 0 * PROJ[["[2,1,1]"]]))) == 0
  ok["kappa_split_nontrivial"] <- max(abs(PROJ[["[2,2]"]] %*% kw)) > 1e-6 && max(abs(kw - PROJ[["[2,2]"]] %*% kw)) > 1e-6 &&
                                  max(abs(kw - p22 / 17 - PROJ[["[2,2]"]] %*% kw)) > 1e-6
  unlink(f); print(ok); if (!all(ok)) quit(status = 1); cat("selftest OK\n")
}

# --------------------------------------------------------------------- main --
main_id <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  if ("--selftest" %in% a) return(selftest_id())
  arg <- function(k, def) { i <- match(k, a); if (is.na(i)) def else a[i + 1] }
  pca <- arg("--pca", file.path(PCA24, "out")); outdir <- arg("--out", file.path(PCA24, "out", "identities"))
  dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
  sink(file.path(outdir, "log.txt"), split = TRUE)
  cat("pca24_identities.R  ", format(Sys.time()), "\n\n"); selftest_id()
  tab <- algebra_rows(); src <- read_sources(); meta <- build_meta()
  for (m in names(ROWS)) {
    cat("\n==", ROWS[[m]], "\n"); D <- extract_dirs(source_files(src[src$name == ROWS[[m]], ]), meta); cat(D$log, sep = "\n")
    o <- order(D$meta$key, method = "radix")
    pf <- file.path(pca, paste0("delta_l2r_", m), "vectors.tsv.gz")
    if (!file.exists(pf)) stop("missing ", pf, " (run the pca step first)")
    cat("  PCA input:", sub(paste0(normalizePath(REPO), "/"), "", normalizePath(pf), fixed = TRUE), " md5", md5_gz(pf), "\n")
    tab <- rbind(tab, data_rows(ROWS[[m]], D$l2r[o, , drop = FALSE], D$r2l[o, , drop = FALSE], D$meta$key[o], pf))
  }
  write_tsv(tab, file.path(outdir, "identities.tsv"))
  op <- options(width = 200); print(tab, row.names = FALSE); options(op)
  bad <- sum(!tab$ok)
  cat(sprintf("\n%s: %d checks, %d failed\n", if (bad) "IDENTITIES FAILED" else "ALL IDENTITIES HOLD", nrow(tab), bad))
  sink()
  if (bad) quit(status = 1)
}
md5_gz <- function(f) { con <- gzfile(f, "rb"); on.exit(close(con)); x <- readBin(con, "raw", 1e9); t <- tempfile(); writeBin(x, t); on.exit(unlink(t), add = TRUE); unname(tools::md5sum(t)) }

if (sys.nframe() == 0) main_id()
