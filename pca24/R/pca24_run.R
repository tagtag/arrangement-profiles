#!/usr/bin/env Rscript
# =============================================================================
# pca24_run.R -- PCA of the 24 values of each written text
#
# Each written text has a value for each of the 24 arrangements of its four
# sentences A, B, C, D: sigma, or Delta_block.  The 24 values are taken as a
# 24-dimensional vector per text, and PCA is run over the texts of all seven
# corpora (Sagawa's five corpora, the Claude-Gemini corpus, the ChatGPT corpus)
# together, separately for each quantity, model and setting (one "source" per
# row of sources.tsv).
#
#   sigma(x_pi)       = [log P_l2r(x_pi) - log P_r2l(x_pi)] / L        (MLM)
#   Delta_block(pi)   = [log P(x_pi) - log P(x_pibar)] / L
#       autoregressive models: stored per arrangement by block_order_pll.py
#                              ("perms"; settings 2A, 2B, and setting 1 once
#                              recomputed with blkord_perms.patch)
#       MLMs: log P = log P_l2r stored by block_sigma_fb.py (as in step 52)
#
# The vectors are used as they are (the user's choice, 2026-12-06): prcomp with
# centring of each arrangement column, no scaling, no within-text centring.
# Delta_block(pi) = -Delta_block(pibar), so for Delta every text's 24 values
# sum to zero and at most 12 principal components have non-zero variance.
#
# Sign of each principal component: chosen so that the loading of the written
# arrangement ABCD is positive (if that loading is below 1e-8 in absolute
# value, the loading of largest absolute value is made positive).
#
# usage
#   Rscript pca24_run.R                       all sources in sources.tsv
#   Rscript pca24_run.R --sources a,b --cores 12 --out DIR   (names or globs,
#                                       separated by ',', '+' or spaces)
#   Rscript pca24_run.R --summary --out DIR   summary table of the finished sources
#   Rscript pca24_run.R --selftest            synthetic data, no repository files
#
# A source whose input files are missing is SKIPPED (reported, not an error).
# Requires: R (>= 4.1), jsonlite.  Graphics: base R pdf() only.
# =============================================================================

suppressPackageStartupMessages(library(jsonlite))

TIE <- 1e-12

# ---------------------------------------------------------------- locations --
script_path <- function() {
  a <- commandArgs(trailingOnly = FALSE)
  f <- sub("^--file=", "", a[grep("^--file=", a)])
  if (length(f) == 0) return(normalizePath("pca24_run.R", mustWork = FALSE))
  normalizePath(f[1])
}
PCA24 <- dirname(dirname(script_path()))          # .../sigma-order/pca24
REPO  <- dirname(PCA24)                            # .../sigma-order

# ------------------------------------------------------------- arrangements --
perm_table <- function() {
  p <- as.matrix(expand.grid(d = 0:3, c = 0:3, b = 0:3, a = 0:3))[, 4:1]
  p <- p[apply(p, 1, function(r) length(unique(r)) == 4), , drop = FALSE]
  p <- p[do.call(order, as.data.frame(p)), , drop = FALSE]     # lexicographic
  keys   <- apply(p, 1, paste, collapse = ",")
  labels <- apply(p, 1, function(r) paste(LETTERS[r + 1], collapse = ""))
  revkey <- apply(p[, 4:1, drop = FALSE], 1, paste, collapse = ",")
  list(perm = unname(p), keys = keys, labels = labels,
       rev = match(revkey, keys), ident = match("0,1,2,3", keys))
}
PT <- perm_table()

midrank <- function(v, x) (sum(v < x - TIE) + 0.5 * sum(abs(v - x) <= TIE)) / length(v)

# ------------------------------------------------------------------ corpora --
SAGAWA <- c("Opus46", "Fable5", "GPT54", "GPT56", "Gemini31")
CORPUS_SET <- function(corpus) ifelse(corpus %in% SAGAWA, "sagawa",
                          ifelse(corpus == "graphcorpus", "ours",
                          ifelse(corpus == "graphcorpus_gpt", "chatgpt", NA)))
SET_LABEL <- c(sagawa = "Sagawa corpora (Ref. [1])",
               ours = "Claude-Gemini corpus", chatgpt = "ChatGPT corpus")
SET_PCH <- c(sagawa = 16, ours = 17, chatgpt = 15)

# generator -> (company, colour).  Hue = company (three hues that pass the
# all-pairs colour checks), shade = model within Sagawa's corpora, shape =
# corpus; so every generator differs from every other one in hue, shape or
# (for Opus46/Fable5 and GPT54/GPT56) shade.
GEN <- data.frame(
  generator = c("Opus46", "Fable5", "claude", "GPT54", "GPT56", "chatgpt",
                "Gemini31", "gemini"),
  set       = c("sagawa", "sagawa", "ours", "sagawa", "sagawa", "chatgpt",
                "sagawa", "ours"),
  company   = c("Anthropic", "Anthropic", "Anthropic", "OpenAI", "OpenAI",
                "OpenAI", "Google", "Google"),
  col       = c("#b04a10", "#f59a5c", "#f47230", "#008a6c", "#36c9a6",
                "#00b894", "#257de0", "#257de0"),
  stringsAsFactors = FALSE)
gen_label <- function(g) {
  s <- GEN$set[match(g, GEN$generator)]
  paste0(g, " (", c(sagawa = "Sagawa", ours = "Claude-Gemini",
                    chatgpt = "ChatGPT corpus")[s], ")")
}

# Python's json writes NaN / Infinity, which are not JSON; read them as null.
read_json_py <- function(f) {
  txt <- paste(readLines(f, warn = FALSE), collapse = "\n")
  txt <- gsub("(?<=[:\\[,\\s])-?(NaN|Infinity)(?=\\s*[,\\]}])", "null", txt, perl = TRUE)
  fromJSON(txt, simplifyVector = FALSE)
}

read_jsonl <- function(f) lapply(readLines(f, warn = FALSE)[nzchar(readLines(f, warn = FALSE))],
                                 fromJSON, simplifyVector = FALSE)

# Metadata of every written text, keyed by "corpus|category|index".
build_meta <- function(repo = REPO) {
  inp <- file.path(repo, "correction", "data", "inputs")
  rows <- list()
  for (cs in list(c("graphcorpus", "graphcorpus_index.json", "corpus_accepted.jsonl"),
                  c("graphcorpus_gpt", "graphcorpus_gpt_index.json", "corpus_accepted_gpt.jsonl"))) {
    ix <- fromJSON(file.path(inp, cs[2]), simplifyVector = FALSE)
    acc <- read_jsonl(file.path(inp, cs[3]))
    gen <- setNames(vapply(acc, function(a) a$generator, ""),
                    vapply(acc, function(a) a$id, ""))
    graph <- setNames(vapply(acc, function(a) a$graph, ""), names(gen))
    for (e in ix) {
      if (is.na(gen[e$id])) stop("no generator for ", e$id, " in ", cs[3])
      if (graph[e$id] != e$graph) stop("graph mismatch for ", e$id)
      rows[[length(rows) + 1]] <- data.frame(
        key = paste(cs[1], e$category, e$index, sep = "|"), corpus = cs[1],
        category = e$category, index = e$index, id = e$id,
        generator = unname(gen[e$id]), text = e$text, stringsAsFactors = FALSE)
    }
  }
  for (c in SAGAWA) {
    f <- file.path(repo, "order-intervention", paste0("fixed_text_", c, ".json"))
    d <- fromJSON(f, simplifyVector = FALSE)
    for (cat in c("causal", "noncausal")) {
      tx <- unlist(d[[paste0(cat, "_texts")]])
      rows[[length(rows) + 1]] <- data.frame(
        key = paste(c, cat, seq_along(tx) - 1, sep = "|"), corpus = c,
        category = cat, index = seq_along(tx) - 1,
        id = paste(c, cat, seq_along(tx) - 1, sep = "_"),
        generator = c, text = tx, stringsAsFactors = FALSE)
    }
  }
  m <- do.call(rbind, rows)
  if (anyDuplicated(m$key)) stop("duplicate text keys in the corpus metadata")
  m$corpus_set <- CORPUS_SET(m$corpus)
  m
}

# ------------------------------------------------------------------ sources --
read_sources <- function(f = file.path(PCA24, "sources.tsv")) {
  s <- read.delim(f, comment.char = "#", stringsAsFactors = FALSE,
                  colClasses = "character")
  s$name <- trimws(s$name)
  s
}
source_files <- function(src, repo = REPO) {
  g <- trimws(strsplit(src$globs, ";", fixed = TRUE)[[1]])
  sort(unique(unlist(lapply(file.path(repo, g), Sys.glob))), method = "radix")   # byte order on every machine
}
corpus_of_file <- function(f) strsplit(basename(f), "__", fixed = TRUE)[[1]][2]

# ------------------------------------------------------------- extraction --
# returns list(meta = data.frame, X = n x 24 matrix, log = character, skipped)
extract_source <- function(src, files, meta) {
  reader <- src$reader
  if (!reader %in% c("sigfb_sigma", "sigfb_delta_l2r", "blkord_perms"))
    stop("unknown reader ", reader)
  K <- PT$keys
  out_meta <- list(); out_X <- list(); skipped <- list(); lg <- character()
  chk_written <- 0; chk_inner <- 0; n_text_bad <- 0; n_text_cmp <- 0
  for (f in files) {
    d <- read_json_py(f)
    corpus <- corpus_of_file(f)
    if (is.na(CORPUS_SET(corpus))) { lg <- c(lg, paste("  ignored (unknown corpus):", f)); next }
    pv <- if (!is.null(d$prefix_space)) d$prefix_space else
          if (!is.null(d$records[[1]]$prefix_space)) d$records[[1]]$prefix_space else NA
    rg <- if (!is.null(d$rearrange)) d$rearrange else
          if (!is.null(d$records[[1]]$rearrange)) d$records[[1]]$rearrange else NA
    lg <- c(lg, sprintf("  %s  md5 %s  records %d  prefix_space %s  rearrange %s",
                        sub(paste0(REPO, "/"), "", f, fixed = TRUE),
                        unname(tools::md5sum(f)), length(d$records),
                        as.character(pv), as.character(rg)))
    for (r in d$records) {
      key <- paste(corpus, r$category, r$index, sep = "|")
      why <- NULL
      if (is.null(r$perms)) why <- "no per-arrangement values ('perms')"
      else if (!identical(as.integer(r$n_blocks), 4L)) why <- "not 4 blocks"
      else if (length(r$perms) != 24 || !all(K %in% names(r$perms))) why <- "not 24 arrangements"
      else if (isTRUE(r$degenerate)) why <- "degenerate"
      if (!is.null(why)) { skipped[[length(skipped) + 1]] <- data.frame(key = key, why = why); next }
      L <- as.numeric(r$T)
      if (reader == "sigfb_sigma") {
        v  <- vapply(K, function(k) as.numeric(r$perms[[k]]$sigma_fb), 0)
        l2 <- vapply(K, function(k) as.numeric(r$perms[[k]]$ll_l2r), 0)
        r2 <- vapply(K, function(k) as.numeric(r$perms[[k]]$ll_r2l), 0)
        chk_written <- max(chk_written, abs(v[PT$ident] - as.numeric(r$sigma_fb_written)))
        chk_inner   <- max(chk_inner, max(abs((l2 - r2) / L - v)))
      } else if (reader == "sigfb_delta_l2r") {
        l2 <- vapply(K, function(k) as.numeric(r$perms[[k]]$ll_l2r), 0)
        v  <- (l2 - l2[PT$rev]) / L
      } else {
        v <- vapply(K, function(k) as.numeric(r$perms[[k]]), 0)
        chk_written <- max(chk_written, abs(v[PT$ident] - as.numeric(r$sigma_written)))
        chk_inner   <- max(chk_inner, abs(midrank(v, v[PT$ident]) - as.numeric(r$percentile_written)))
      }
      mi <- match(key, meta$key)
      if (is.na(mi)) stop("record ", key, " in ", f, " is not in the corpus metadata")
      if (!is.null(r$text)) {
        n_text_cmp <- n_text_cmp + 1
        if (trimws(r$text) != trimws(meta$text[mi])) n_text_bad <- n_text_bad + 1
      }
      out_meta[[length(out_meta) + 1]] <- data.frame(
        key = key, corpus = corpus, corpus_set = meta$corpus_set[mi],
        generator = meta$generator[mi], category = r$category,
        index = as.integer(r$index), id = meta$id[mi], T = L,
        stringsAsFactors = FALSE)
      out_X[[length(out_X) + 1]] <- v
    }
  }
  if (length(out_X) == 0) return(NULL)
  M <- do.call(rbind, out_meta)
  X <- do.call(rbind, out_X); colnames(X) <- PT$labels
  if (anyDuplicated(M$key)) stop("the same text appears twice in source ", src$name)
  if (n_text_bad > 0) stop(n_text_bad, " records whose text differs from the corpus file")
  if (reader == "sigfb_sigma")
    lg <- c(lg, sprintf("  check: max |sigma(ABCD) - sigma_fb_written| %.2e;  max |(ll_l2r - ll_r2l)/T - sigma_fb| %.2e",
                        chk_written, chk_inner))
  if (reader == "blkord_perms")
    lg <- c(lg, sprintf("  check: max |Delta(ABCD) - sigma_written| %.2e;  max |midrank recomputed - percentile_written| %.2e",
                        chk_written, chk_inner))
  if (reader != "blkord_perms")
    lg <- c(lg, sprintf("  check: text of %d records identical to the corpus files", n_text_cmp))
  asym <- max(abs(X + X[, PT$rev]))
  if (src$quantity == "delta")
    lg <- c(lg, sprintf("  check: max |Delta(pi) + Delta(pibar)| %.2e (antisymmetry)", asym))
  list(meta = M, X = X, log = lg, chk = c(written = chk_written, inner = chk_inner, asym = asym),
       skipped = if (length(skipped)) do.call(rbind, skipped) else NULL)
}

# --------------------------------------------------------------------- PCA --
run_pca <- function(X) {
  p <- prcomp(X, center = TRUE, scale. = FALSE)
  for (j in seq_len(ncol(p$rotation))) {
    a <- p$rotation[if ("ABCD" %in% rownames(p$rotation)) "ABCD" else 1, j]
    s <- if (abs(a) >= 1e-8) sign(a) else sign(p$rotation[which.max(abs(p$rotation[, j])), j])
    if (s < 0) { p$rotation[, j] <- -p$rotation[, j]; p$x[, j] <- -p$x[, j] }
  }
  v <- p$sdev^2
  list(pca = p, var = v, frac = v / sum(v), rank = sum(v > 1e-10 * sum(v)))
}

# ------------------------------------------------- causal vs non-causal --
# Separation of causal from non-causal texts in a plane of two principal
# components: Mahalanobis distance D between the two group means with the
# pooled within-group covariance (the linear discriminant criterion; D^2 is
# Hotelling's T^2 up to the factor n1 n2 / (n1 + n2)), and the AUC of the
# discriminant score w'z, w = S_within^-1 (mean_causal - mean_noncausal),
# i.e. P(score of a causal text > score of a non-causal text), ties half.
sep_stats <- function(Z, causal) {
  Z <- as.matrix(Z); c1 <- Z[causal, , drop = FALSE]; c0 <- Z[!causal, , drop = FALSE]
  d <- colMeans(c1) - colMeans(c0)
  Sw <- ((nrow(c1) - 1) * cov(c1) + (nrow(c0) - 1) * cov(c0)) / (nrow(Z) - 2)
  w <- solve(Sw, d)
  sc <- drop(Z %*% w)
  r <- rank(sc); n1 <- sum(causal); n0 <- sum(!causal)
  list(D = sqrt(sum(d * w)), AUC = (sum(r[causal]) - n1 * (n1 + 1) / 2) / (n1 * n0), w = w)
}
# every pair of principal components with non-zero variance, best first
pair_table <- function(S, causal, rank, frac) {
  pr <- t(combn(seq_len(rank), 2))
  st <- t(apply(pr, 1, function(ab) { z <- sep_stats(S[, ab], causal); c(z$D, z$AUC) }))
  tab <- data.frame(PCa = pr[, 1], PCb = pr[, 2], D = st[, 1], AUC = st[, 2],
                    pct_a = 100 * frac[pr[, 1]], pct_b = 100 * frac[pr[, 2]])
  tab[order(-tab$D), ]
}

# ------------------------------------------------------------------- plots --
pt_style <- function(M) {
  i <- match(M$generator, GEN$generator)
  list(col = adjustcolor(GEN$col[i], alpha.f = 0.6), pch = SET_PCH[M$corpus_set])
}
legend_panel <- function(M) {
  par(mar = c(0, 0, 2, 0)); plot.new()
  g <- GEN[GEN$generator %in% M$generator, ]
  n <- table(factor(M$generator, levels = g$generator))
  legend("topleft", bty = "n", cex = 0.85, pt.cex = 1.2,
         title = "generator (corpus)", title.adj = 0,
         legend = paste0(gen_label(g$generator), "  n=", as.integer(n)),
         col = g$col, pch = SET_PCH[g$set])
  legend("bottomleft", bty = "n", cex = 0.85, pt.cex = 1.2, title = "corpus",
         title.adj = 0, legend = c(SET_LABEL[names(SET_PCH)], "large outlined symbol:",
                                   "  mean of the generator's texts"),
         pch = c(SET_PCH, NA, NA), col = "grey30")
}
scatter_pair <- function(S, M, a, b, fr, title, seed = 1) {
  xl <- range(S[, a]); yl <- range(S[, b])
  st <- pt_style(M)
  set.seed(seed); o <- sample(nrow(M))           # random drawing order
  layout(matrix(1:3, 1), widths = c(1, 1, 0.62))
  for (cat in c("causal", "noncausal")) {
    par(mar = c(4.2, 4.2, 3, 0.8))
    k <- o[M$category[o] == cat]
    plot(NA, xlim = xl, ylim = yl, xlab = sprintf("PC%d (%.1f%%)", a, 100 * fr[a]),
         ylab = sprintf("PC%d (%.1f%%)", b, 100 * fr[b]), las = 1,
         main = sprintf("%s texts (n=%d)", c(causal = "causal", noncausal = "non-causal")[cat], length(k)),
         cex.main = 1)
    abline(h = 0, v = 0, col = "grey85")
    points(S[k, a], S[k, b], col = st$col[k], pch = st$pch[k], cex = 0.55)
    # mean of each generator: large symbol with a dark outline
    for (gg in unique(M$generator[k])) {
      kk <- k[M$generator[k] == gg]; gi <- match(gg, GEN$generator)
      pc <- c(`16` = 21, `17` = 24, `15` = 22)[as.character(SET_PCH[GEN$set[gi]])]
      points(mean(S[kk, a]), mean(S[kk, b]), pch = pc, bg = GEN$col[gi], col = "grey10",
             cex = 1.9, lwd = 1.2)
    }
  }
  legend_panel(M)
  mtext(title, side = 3, outer = TRUE, line = 0.4, font = 2)
}
# One panel: causal texts filled symbols, non-causal texts open symbols, shape
# = corpus, colour = generator.  Large symbols: means of each generator's
# causal (filled) and non-causal (open) texts, joined by a line.
scatter_best <- function(S, M, a, b, fr, title, sp, k, seed = 1) {
  causal <- M$category == "causal"
  gi <- match(M$generator, GEN$generator)
  pch_c <- SET_PCH[M$corpus_set]                              # 16 17 15 filled
  pch_n <- c(`16` = 1, `17` = 2, `15` = 0)[as.character(pch_c)] # open versions
  set.seed(seed); o <- sample(nrow(M))
  layout(matrix(1:2, 1), widths = c(1.45, 0.62))
  par(mar = c(4.2, 4.2, 3.6, 0.8))
  plot(NA, xlim = range(S[, a]), ylim = range(S[, b]), las = 1,
       xlab = sprintf("PC%d (%.1f%%)", a, 100 * fr[a]), ylab = sprintf("PC%d (%.1f%%)", b, 100 * fr[b]),
       main = sprintf("PC%d vs PC%d: the pair (of %d components) that best separates causal from non-causal texts\nMahalanobis distance D = %.3f, AUC of the discriminant = %.3f   (causal n=%d, non-causal n=%d)",
                      a, b, k, sp$D, sp$AUC, sum(causal), sum(!causal)), cex.main = 0.9, font.main = 1)
  abline(h = 0, v = 0, col = "grey85")
  points(S[o, a], S[o, b], col = adjustcolor(GEN$col[gi[o]], 0.6),
         pch = ifelse(causal[o], pch_c[o], pch_n[o]), cex = 0.6, lwd = 0.8)
  for (gg in GEN$generator[GEN$generator %in% M$generator]) {
    j <- match(gg, GEN$generator); pc <- SET_PCH[GEN$set[j]]
    k1 <- M$generator == gg & causal; k0 <- M$generator == gg & !causal
    m1 <- c(mean(S[k1, a]), mean(S[k1, b])); m0 <- c(mean(S[k0, a]), mean(S[k0, b]))
    segments(m0[1], m0[2], m1[1], m1[2], col = "grey10", lwd = 3)
    segments(m0[1], m0[2], m1[1], m1[2], col = GEN$col[j], lwd = 1.6)
    points(m0[1], m0[2], pch = c(`16` = 21, `17` = 24, `15` = 22)[as.character(pc)],
           bg = "white", col = GEN$col[j], cex = 2, lwd = 2.4)
    points(m1[1], m1[2], pch = c(`16` = 21, `17` = 24, `15` = 22)[as.character(pc)],
           bg = GEN$col[j], col = "grey10", cex = 2, lwd = 1.2)
  }
  par(mar = c(0, 0, 3.6, 0)); plot.new()
  g <- GEN[GEN$generator %in% M$generator, ]
  n1 <- table(factor(M$generator[causal], levels = g$generator))
  n0 <- table(factor(M$generator[!causal], levels = g$generator))
  legend("topleft", bty = "n", cex = 0.82, pt.cex = 1.2, title = "generator (corpus)   n causal / non-causal",
         title.adj = 0, legend = paste0(gen_label(g$generator), "  ", as.integer(n1), " / ", as.integer(n0)),
         col = g$col, pch = SET_PCH[g$set])
  sets <- names(SET_PCH)[names(SET_PCH) %in% M$corpus_set]
  legend("bottomleft", bty = "n", cex = 0.82, pt.cex = 1.2, title = "symbol", title.adj = 0,
         legend = c(as.vector(rbind(paste(SET_LABEL[sets], "- causal"), paste(SET_LABEL[sets], "- non-causal"))),
                    "large symbols: means of each generator", "  (filled causal, open non-causal,", "   joined by a line)"),
         pch = c(as.vector(rbind(SET_PCH[sets], c(`16` = 1, `17` = 2, `15` = 0)[as.character(SET_PCH[sets])])), NA, NA, NA),
         col = "grey25")
  mtext(title, side = 3, outer = TRUE, line = 0.4, font = 2)
}

small_multiples <- function(S, M, fr, title) {
  g <- GEN$generator[GEN$generator %in% M$generator]
  xl <- range(S[, 1]); yl <- range(S[, 2])
  layout(matrix(seq_len(16), 4, byrow = TRUE))
  par(mar = c(2.2, 2.2, 1.6, 0.4), mgp = c(1.2, 0.35, 0), tcl = -0.2)
  for (gg in g) for (cat in c("causal", "noncausal")) {
    plot(S[, 1], S[, 2], col = "grey88", pch = 16, cex = 0.3, xlim = xl, ylim = yl,
         xlab = "PC1", ylab = "PC2", cex.axis = 0.7, cex.lab = 0.75,
         main = sprintf("%s, %s", gen_label(gg), c(causal = "causal", noncausal = "non-causal")[cat]),
         cex.main = 0.75, font.main = 1)
    k <- which(M$generator == gg & M$category == cat)
    gi <- match(gg, GEN$generator)
    points(S[k, 1], S[k, 2], col = adjustcolor(GEN$col[gi], 0.75),
           pch = SET_PCH[GEN$set[gi]], cex = 0.45)
  }
  mtext(sprintf("%s -- PC1 (%.1f%%) vs PC2 (%.1f%%), one generator per panel (grey: all texts)",
                title, 100 * fr[1], 100 * fr[2]), side = 3, outer = TRUE, line = 0.4, font = 2)
}
loadings_page <- function(P, title) {
  layout(matrix(c(1, 2, 3, 4), 2, byrow = TRUE))
  par(mar = c(4.2, 5.2, 2.6, 0.8), mgp = c(3.8, 0.7, 0))
  k <- min(12, length(P$frac))
  barplot(100 * P$frac[1:k], names.arg = paste0("PC", 1:k), las = 2, col = "grey55",
          border = NA, ylab = "% of variance", main = "variance explained", cex.names = 0.8)
  for (j in 1:3) {
    if (j > ncol(P$pca$rotation)) { plot.new(); next }
    l <- P$pca$rotation[, j]
    bp <- barplot(l, names.arg = PT$labels, las = 2, cex.names = 0.7, border = NA,
                  col = ifelse(l >= 0, "grey35", "grey70"), ylab = "loading",
                  main = sprintf("loadings of PC%d (%.1f%%)", j, 100 * P$frac[j]))
    abline(v = bp[c(6, 12, 18)] + diff(bp[1:2]) / 2, col = "grey80", lty = 3)
    mtext("first sentence: A | B | C | D", side = 1, line = 2.9, cex = 0.65)
  }
  mtext(title, side = 3, outer = TRUE, line = 0.4, font = 2)
}

source_title <- function(src)
  sprintf("%s, %s, %s", c(sigma = "sigma", delta = "Delta_block")[src$quantity],
          src$evaluator, src$setting_label)

# ------------------------------------------------------------- one source --
do_source <- function(src, meta, outdir) {
  files <- source_files(src)
  if (length(files) == 0)
    return(list(name = src$name, status = "SKIPPED", msg = "input files not found"))
  ex <- extract_source(src, files, meta)
  if (is.null(ex)) return(list(name = src$name, status = "SKIPPED",
                               msg = "no record with 24 values"))
  od <- file.path(outdir, src$name); dir.create(od, recursive = TRUE, showWarnings = FALSE)
  P <- run_pca(ex$X); S <- P$pca$x; M <- ex$meta
  npc <- min(10, ncol(S))
  causal <- M$category == "causal"
  pt <- pair_table(S, causal, P$rank, P$frac)
  ba <- pt$PCa[1]; bb <- pt$PCb[1]; bsp <- sep_stats(S[, c(ba, bb)], causal)
  write.table(transform(pt, D = round(D, 6), AUC = round(AUC, 6), pct_a = round(pct_a, 3), pct_b = round(pct_b, 3)),
              file.path(od, "separation.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  by_set <- do.call(rbind, lapply(names(SET_LABEL), function(cs) {
    k <- M$corpus_set == cs
    if (sum(k & causal) < 3 || sum(k & !causal) < 3) return(NULL)
    z <- sep_stats(S[k, c(ba, bb)], causal[k])
    data.frame(corpus_set = cs, n_causal = sum(k & causal), n_noncausal = sum(k & !causal),
               D = round(z$D, 3), AUC = round(z$AUC, 3))
  }))
  # tables
  write.table(cbind(M[, c("id", "corpus", "corpus_set", "generator", "category", "index", "T")],
                    round(ex$X, 10)),
              gzfile(file.path(od, "vectors.tsv.gz")), sep = "\t", quote = FALSE, row.names = FALSE)
  write.table(cbind(M[, c("id", "corpus", "corpus_set", "generator", "category")],
                    round(S[, 1:npc, drop = FALSE], 8)),
              file.path(od, "scores.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  write.table(data.frame(arrangement = PT$labels, round(P$pca$rotation[, 1:npc, drop = FALSE], 8)),
              file.path(od, "loadings.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  write.table(data.frame(PC = seq_along(P$var), variance = signif(P$var, 8),
                         percent = round(100 * P$frac, 4),
                         cumulative = round(100 * cumsum(P$frac), 4)),
              file.path(od, "variance.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  grp <- interaction(M$corpus_set, M$generator, M$category, drop = TRUE, sep = "|")
  cen <- do.call(rbind, lapply(split(seq_len(nrow(M)), grp), function(k) {
    data.frame(corpus_set = M$corpus_set[k[1]], generator = M$generator[k[1]],
               category = M$category[k[1]], n = length(k),
               t(round(colMeans(S[k, 1:3, drop = FALSE]), 6)),
               setNames(as.list(round(apply(S[k, 1:3, drop = FALSE], 2, sd), 6)),
                        paste0("sd_PC", 1:3)), check.names = FALSE)
  }))
  cen <- cen[order(match(cen$generator, GEN$generator), cen$category), ]
  write.table(cen, file.path(od, "centroids.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  # figures
  ttl <- source_title(src)
  pdf(file.path(od, paste0("pca_", src$name, ".pdf")), width = 12, height = 6.5)
  par(oma = c(0, 0, 2, 0))
  scatter_best(S, M, ba, bb, P$frac, ttl, bsp, P$rank)
  par(oma = c(0, 0, 2, 0))
  scatter_pair(S, M, 1, 2, P$frac, ttl)
  if (ncol(S) >= 3) { scatter_pair(S, M, 1, 3, P$frac, ttl); scatter_pair(S, M, 2, 3, P$frac, ttl) }
  par(oma = c(0, 0, 2, 0)); small_multiples(S, M, P$frac, ttl)
  par(oma = c(0, 0, 2, 0)); loadings_page(P, ttl)
  invisible(dev.off())
  # log
  tab <- table(factor(M$corpus_set, levels = names(SET_LABEL)), M$category)
  wr <- apply(ex$X, 1, function(v) midrank(v, v[PT$ident]))
  cross <- aggregate(data.frame(midrank_ABCD = wr, value_ABCD = ex$X[, PT$ident]),
                     list(corpus_set = M$corpus_set, category = M$category), median)
  lg <- c(sprintf("== %s   (%s)", src$name, ttl),
          sprintf("   reader %s;  %d input files", src$reader, length(files)), ex$log,
          "   texts used (corpus x category):",
          paste0("     ", capture.output(print(tab))),
          if (!is.null(ex$skipped)) c(sprintf("   records skipped: %d", nrow(ex$skipped)),
                                      paste0("     ", capture.output(print(table(ex$skipped$why))))),
          "   written arrangement ABCD, medians (compare with correction/logs 45, 52):",
          paste0("     ", capture.output(print(cross, digits = 4, row.names = FALSE))),
          sprintf("   causal vs non-causal: best pair PC%d-PC%d of %d components (D %.3f, AUC %.3f); next: %s",
                  ba, bb, P$rank, bsp$D, bsp$AUC,
                  paste(sprintf("PC%d-PC%d %.3f", pt$PCa[2:4], pt$PCb[2:4], pt$D[2:4]), collapse = ", ")),
          "   the same plane within each corpus set (own pooled covariance):",
          paste0("     ", capture.output(print(by_set, row.names = FALSE))),
          sprintf("   rank %d;  %% variance PC1..PC5: %s", P$rank,
                  paste(sprintf("%.2f", 100 * P$frac[1:min(5, length(P$frac))]), collapse = " ")))
  writeLines(lg, file.path(od, "log.txt"))
  list(name = src$name, status = "OK", msg = sprintf("%d texts", nrow(M)), log = lg)
}

# ----------------------------------------------------------------- summary --
write_summary <- function(outdir, sources) {
  rows <- list()
  for (i in seq_len(nrow(sources))) {
    s <- sources[i, ]; od <- file.path(outdir, s$name)
    if (!file.exists(file.path(od, "variance.tsv"))) next
    v <- read.delim(file.path(od, "variance.tsv"))
    sc <- read.delim(file.path(od, "scores.tsv"), stringsAsFactors = FALSE)
    n <- table(factor(sc$corpus_set, levels = names(SET_LABEL)))
    rows[[length(rows) + 1]] <- data.frame(
      source = s$name, quantity = s$quantity, evaluator = s$evaluator, setting = s$setting,
      n_sagawa = n[["sagawa"]], n_ours = n[["ours"]], n_chatgpt = n[["chatgpt"]],
      rank = sum(v$variance > 1e-10 * sum(v$variance)),
      t(setNames(round(v$percent[1:5], 2), paste0("pct_PC", 1:5))),
      cum_PC1_3 = round(v$cumulative[3], 2),
      best_pair = if (file.exists(file.path(od, "separation.tsv"))) {
        sp <- read.delim(file.path(od, "separation.tsv"), nrows = 1)
        sprintf("PC%d-PC%d", sp$PCa, sp$PCb) } else NA,
      D = if (file.exists(file.path(od, "separation.tsv"))) read.delim(file.path(od, "separation.tsv"), nrows = 1)$D else NA,
      AUC = if (file.exists(file.path(od, "separation.tsv"))) read.delim(file.path(od, "separation.tsv"), nrows = 1)$AUC else NA,
      check.names = FALSE)
  }
  if (!length(rows)) return(invisible(NULL))
  tab <- do.call(rbind, rows)
  write.table(tab, file.path(outdir, "summary.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  invisible(tab)
}

# ---------------------------------------------------------------- selftest --
selftest <- function() {
  ok <- TRUE
  check <- function(name, cond) {
    cat(sprintf("  [%s] %s\n", if (isTRUE(cond)) "ok " else "FAIL", name))
    if (!isTRUE(cond)) ok <<- FALSE
  }
  cat("pca24_run.R selftest\n")
  check("24 arrangements, lexicographic, ABCD first and DCBA last",
        length(PT$keys) == 24 && PT$labels[1] == "ABCD" && PT$labels[24] == "DCBA")
  check("key '2,0,1,3' is labelled CABD", PT$labels[match("2,0,1,3", PT$keys)] == "CABD")
  check("reverse of CABD is DBAC", PT$labels[PT$rev[match("CABD", PT$labels)]] == "DBAC")
  check("reversal is an involution", all(PT$rev[PT$rev] == seq_along(PT$rev)))
  inv <- apply(PT$perm, 1, function(p) sum(outer(p, p, ">")[upper.tri(diag(4))]))
  cpat <- 3 - inv                              # antisymmetric: inv(pibar) = 6 - inv(pi)
  check("planted pattern is antisymmetric", all(cpat == -cpat[PT$rev]))
  set.seed(7)
  td <- tempfile("pca24_selftest"); dir.create(td)
  n <- 40; amp <- c(rep(1, n / 2), rep(0, n / 2))     # first half carries the pattern
  mk_delta <- function(i) {                             # antisymmetric noise + pattern
    e <- rnorm(24, sd = 0.05); e <- (e - e[PT$rev]) / 2
    0.4 * amp[i] * cpat / sqrt(sum(cpat^2)) + e
  }
  D <- t(vapply(seq_len(n), mk_delta, numeric(24)))
  Tn <- sample(30:60, n, replace = TRUE)
  cats <- rep(c("causal", "noncausal"), length.out = n)
  idx <- ave(seq_len(n), cats, FUN = seq_along) - 1
  texts <- paste("Sentence one.", "Sentence two.", "Sentence three.", paste0("Text ", seq_len(n), "."))
  # sigfb file: ll_l2r chosen so that (l2r(pi) - l2r(pibar)) / T = D, sigma = given
  Sg <- matrix(rnorm(n * 24, sd = 0.1), n)
  recs <- lapply(seq_len(n), function(i) {
    l2 <- -50 + Tn[i] * D[i, ] / 2
    r2 <- l2 - Tn[i] * Sg[i, ]
    perms <- setNames(lapply(1:24, function(k) list(sigma_fb = Sg[i, k], ll_l2r = l2[k], ll_r2l = r2[k])), PT$keys)
    list(T = Tn[i], n_blocks = 4, n_perms = 24, degenerate = FALSE,
         sigma_fb_written = Sg[i, PT$ident], category = cats[i], index = idx[i],
         text = texts[i], perms = perms)
  })
  write_json(list(meta = list(prefix_space = TRUE), records = recs),
             file.path(td, "sigfb_TEST__Opus46__0-1.json"), auto_unbox = TRUE, digits = NA)
  recs2 <- lapply(seq_len(n), function(i) {
    v <- D[i, ]
    list(category = cats[i], index = idx[i], T = Tn[i], n_blocks = 4, n_perms = 24,
         sigma_written = v[PT$ident], percentile_written = midrank(v, v[PT$ident]),
         perms = setNames(as.list(v), PT$keys))
  })
  write_json(list(prefix_space = TRUE, rearrange = "text", records = recs2),
             file.path(td, "blkord_TEST__Opus46__0-1.json"), auto_unbox = TRUE, digits = NA)
  meta <- data.frame(key = paste("Opus46", cats, idx, sep = "|"), corpus = "Opus46",
                     category = cats, index = idx, id = paste0("t", seq_len(n)),
                     generator = "Opus46", text = texts, corpus_set = "sagawa",
                     stringsAsFactors = FALSE)
  mk_src <- function(name, q, reader, glob) data.frame(name = name, quantity = q,
    evaluator = "TEST", setting = "-", setting_label = "selftest", reader = reader,
    globs = glob, stringsAsFactors = FALSE)
  f1 <- file.path(td, "sigfb_TEST__Opus46__0-1.json"); f2 <- file.path(td, "blkord_TEST__Opus46__0-1.json")
  e1 <- extract_source(mk_src("s", "sigma", "sigfb_sigma", ""), f1, meta)
  e2 <- extract_source(mk_src("d", "delta", "sigfb_delta_l2r", ""), f1, meta)
  e3 <- extract_source(mk_src("b", "delta", "blkord_perms", ""), f2, meta)
  check("sigma read back exactly", max(abs(e1$X - Sg)) < 1e-12)
  check("Delta_block from ll_l2r equals the planted values", max(abs(e2$X - D)) < 1e-9)
  check("Delta_block from 'perms' equals the planted values", max(abs(e3$X - D)) < 1e-12)
  check("internal checks of the readers are at rounding level",
        max(e1$chk[c("written", "inner")]) < 1e-9 && max(e3$chk[c("written", "inner")]) < 1e-12)
  check("Delta from both readers is antisymmetric", max(e2$chk["asym"], e3$chk["asym"]) < 1e-9)
  P <- run_pca(e2$X)
  check("Delta: at most 12 components with variance", P$rank <= 12)
  check("PC1 loading is the planted pattern (|cor| > 0.99)",
        abs(cor(P$pca$rotation[, 1], cpat)) > 0.99)
  check("PC1 separates texts carrying the pattern",
        min(P$pca$x[amp == 1, 1]) > max(P$pca$x[amp == 0, 1]))
  check("sign convention: loading of ABCD positive on PC1", P$pca$rotation["ABCD", 1] > 0)
  pf <- file.path(td, "plot.pdf"); pdf(pf, 12, 6.5); par(oma = c(0, 0, 2, 0))
  M <- e2$meta
  scatter_best(P$pca$x, M, 1, 2, P$frac, "selftest", sep_stats(P$pca$x[, 1:2], M$category == "causal"), P$rank)
  par(oma = c(0, 0, 2, 0)); scatter_pair(P$pca$x, M, 1, 2, P$frac, "selftest")
  par(oma = c(0, 0, 2, 0)); small_multiples(P$pca$x, M, P$frac, "selftest")
  par(oma = c(0, 0, 2, 0)); loadings_page(P, "selftest"); invisible(dev.off())
  check("figures written", file.exists(pf) && file.info(pf)$size > 5000)
  set.seed(11); nn <- 600; cz <- rep(c(TRUE, FALSE), nn / 2)
  Z <- cbind(rnorm(nn, sd = 3), rnorm(nn, sd = 2), rnorm(nn, sd = 1.5), rnorm(nn, sd = 1) + 1.2 * cz)
  pz <- run_pca(Z %*% qr.Q(qr(matrix(rnorm(16), 4))))           # rotate, then PCA
  pt <- pair_table(pz$pca$x, cz, pz$rank, pz$frac)
  check("best pair contains the low-variance component carrying the group difference",
        4 %in% c(pt$PCa[1], pt$PCb[1]))
  check("D in the best plane is near the planted 1.2", abs(sep_stats(pz$pca$x[, c(pt$PCa[1], pt$PCb[1])], cz)$D - 1.2) < 0.25)
  ss <- sep_stats(cbind(c(rnorm(200), rnorm(200)), rnorm(400)), rep(c(TRUE, FALSE), each = 200))
  check("no difference: AUC near 0.5 (in-sample, so slightly above)", ss$AUC < 0.6)
  cat(if (ok) "ALL CHECKS PASS\n" else "SOME CHECKS FAILED\n")
  unlink(td, recursive = TRUE)
  ok
}

# -------------------------------------------------------------------- main --
main <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  get <- function(flag, default) { i <- match(flag, a); if (is.na(i)) default else a[i + 1] }
  if ("--selftest" %in% a) quit(status = if (selftest()) 0 else 1)
  outdir <- get("--out", file.path(PCA24, "out"))
  sources <- read_sources(get("--sources-file", file.path(PCA24, "sources.tsv")))
  if ("--summary" %in% a) {
    tab <- write_summary(outdir, sources)
    if (!is.null(tab)) print(tab, row.names = FALSE) else cat("no finished source in", outdir, "\n")
    quit(status = 0)
  }
  want <- get("--sources", "all")
  if (want != "all") {
    pat <- strsplit(trimws(want), "[,+ ]+")[[1]]      # ',' '+' or ' ' between names
    keep <- Reduce(`|`, lapply(glob2rx(pat), grepl, x = sources$name))
    sources <- sources[keep, , drop = FALSE]
  }
  cores <- as.integer(get("--cores", Sys.getenv("NCPUS", "1")))
  dir.create(outdir, recursive = TRUE, showWarnings = FALSE)
  cat(sprintf("# pca24_run.R  %s  host %s  %s  jsonlite %s\n", format(Sys.time()),
              Sys.info()[["nodename"]], R.version.string, as.character(packageVersion("jsonlite"))))
  cat(sprintf("# repository %s\n# %d source(s), %d core(s), output %s\n",
              REPO, nrow(sources), cores, outdir))
  meta <- build_meta()
  cat(sprintf("# corpus metadata: %d written texts\n", nrow(meta)))
  run1 <- function(i) tryCatch(do_source(sources[i, ], meta, outdir),
                               error = function(e) list(name = sources$name[i], status = "FAILED",
                                                        msg = conditionMessage(e)))
  res <- if (cores > 1) parallel::mclapply(seq_len(nrow(sources)), run1, mc.cores = cores,
                                           mc.preschedule = FALSE)
         else lapply(seq_len(nrow(sources)), run1)
  for (r in res) if (!is.null(r$log)) cat(r$log, sep = "\n")
  cat("\n# status\n")
  for (r in res) cat(sprintf("%-8s %-24s %s\n", r$status, r$name, r$msg))
  tab <- write_summary(outdir, read_sources(get("--sources-file", file.path(PCA24, "sources.tsv"))))
  if (!is.null(tab)) { cat("\n# summary (", file.path(outdir, "summary.tsv"), ")\n", sep = ""); print(tab, row.names = FALSE) }
  quit(status = if (any(vapply(res, function(r) r$status == "FAILED", TRUE))) 1 else 0)
}

if (sys.nframe() == 0) main()
