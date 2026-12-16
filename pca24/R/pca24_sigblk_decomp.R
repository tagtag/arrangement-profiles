#!/usr/bin/env Rscript
# =============================================================================
# pca24_sigblk_decomp.R -- why does only log P_r2l favour sentence A at the
# ends?  Splits the effect over the sentences whose tokens carry it.
# The analysis below was fixed before the rerun's results were seen.
#
# Background (pca24_sigma_l2r_r2l.R): the causal - non-causal difference of
# "A at either end rather than in the middle" in sigma comes from log P_r2l
# (positive for all 3 models x 3 corpus sets); in log P_l2r it is about 0 for
# LLaDA and iLLaDA.  r2l reveals the text from its last token to its first, so
# with A at the end A's tokens are predicted first, with no other sentence
# revealed (everything else masked), and with A at the front they are predicted
# last, with the other three sentences revealed to their right (l2r is the
# mirror image).
#
# Input: blocks.tsv.gz of pca24_sigblk_check.R.  For arrangement pi, sentence s
# and part q (first token, early half, late half, last token of s),
# S_dir(pi, s, q) is the summed log P of those tokens.  Then
#     log P_dir(pi) / T = sum over s and q of S_dir(pi, s, q) / T,
# and since "first", "last" and "ends" are linear in the 24 values,
#     ends_A(log P_dir / T) = sum over s, q of ends_A(S_dir(., s, q) / T)
# exactly.  Component A = A's own tokens; B, C, D = the other sentences'
# tokens, as A's position changes; sigma = l2r - r2l component by component.
#   first = mean over the 6 orders with A in position 1 - mean over the 12
#           with A in position 2 or 3;  last = the same with position 4;
#   ends = (first + last) / 2;  first_minus_last = first - last.
#
# Tables (causal - non-causal: difference of means, Welch 95% CI, t, p; all
# corpora, the three corpus sets, and each generator):
#   1. ends of A per direction (l2r, r2l, sigma) and component (A, B, C, D,
#      others = B + C + D, total)
#   2. the same for first, last and first_minus_last
#   3. A's own tokens: first token, early half, late half, last token
#   4. r2l ends of A, own tokens vs the others, per generator
#   5. tokens per sentence, causal vs non-causal (written order)
#   check: components add up to the total (exactly), and the total equals the
#          r2l A-at-ends effect of check.txt when no text was left out
#
# Output (--out, default pca24/out/sigblk): decomp.tsv (every table),
#   decomp_log.txt, decomp_A.pdf (p.1 components, p.2 parts of A)
# usage: Rscript R/pca24_sigblk_decomp.R [--blocks FILE] [--out DIR]
#        Rscript R/pca24_sigblk_decomp.R --selftest
# =============================================================================

get_script_dir <- function() {
  a <- commandArgs(trailingOnly = FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)])
  if (length(f)) dirname(normalizePath(f)) else getwd()
}
if (!exists("PCA24_R_DIR")) PCA24_R_DIR <- get_script_dir()
source(file.path(PCA24_R_DIR, "pca24_sigma_l2r_r2l.R"))   # pos_effects, welch, SETS, SET_COL, PT, pos_of, write_tsv, pr

PARTS <- c("first", "early", "late", "last")
COMPS <- c("A", "B", "C", "D", "others", "total")
DIRS <- c("l2r", "r2l", "sigma")
EFFECTS <- c("ends", "first", "last", "first_minus_last")

# blocks of one model -> list(meta = one row per text, S = S[[dir]][[sentence]][[part]] = n x 24 matrix / T)
make_arrays <- function(B) {
  B$tkey <- paste(B$corpus, B$category, B$index, sep = "|")
  ko <- match(B$order, PT$labels); if (anyNA(ko)) stop("unknown arrangement label")
  B <- B[order(B$tkey, ko, match(B$sentence, LETTERS)), ]
  tk <- unique(B$tkey); n <- length(tk)
  if (nrow(B) != 96 * n) stop("blocks: not 24 x 4 rows for every text")
  M <- B[seq(1, nrow(B), by = 96), c("tkey", "corpus", "corpus_set", "generator", "category", "index", "T")]
  if (!all(B$order == rep(rep(PT$labels, each = 4), n)) || !all(B$sentence == rep(LETTERS[1:4], 24 * n))) stop("blocks: rows out of order")
  S <- list()
  for (d in c("l2r", "r2l")) { S[[d]] <- list()
    for (s in 1:4) { S[[d]][[LETTERS[s]]] <- list()
      for (q in PARTS) { x <- B[[paste(d, q, sep = "_")]]; A <- array(x, c(4, 24, n))   # sentence x arrangement x text
        S[[d]][[LETTERS[s]]][[q]] <- t(A[s, , ]) / M$T } } }
  W <- B[B$order == "ABCD", ]; nt <- matrix(W$ntok, ncol = 4, byrow = TRUE, dimnames = list(NULL, LETTERS[1:4]))
  list(meta = M, S = S, ntok = nt)
}

# component x part x direction -> n x 24 matrix
comp_matrix <- function(S, d, comp, part) {
  sents <- switch(comp, others = c("B", "C", "D"), total = LETTERS[1:4], comp)
  parts <- if (part == "all") PARTS else part
  one <- function(dd) Reduce(`+`, lapply(sents, function(s) Reduce(`+`, S[[dd]][[s]][parts])))
  if (d == "sigma") one("l2r") - one("r2l") else one(d)
}

effects_A <- function(Q) { e <- pos_effects(Q); f <- e$first[, 1]; l <- e$last[, 1]
  list(ends = (f + l) / 2, first = f, last = l, first_minus_last = f - l) }

decomp_table <- function(model, X, groups) {
  cz <- X$meta$category == "causal"; out <- list()
  for (d in DIRS) for (comp in COMPS) for (part in c("all", PARTS)) {
    E <- effects_A(comp_matrix(X$S, d, comp, part))
    for (ef in EFFECTS) for (g in names(groups)) { k <- groups[[g]]
      if (sum(k & cz) < 2 || sum(k & !cz) < 2) next
      w <- welch(E[[ef]][k & cz], E[[ef]][k & !cz])
      out[[length(out) + 1]] <- data.frame(model = model, direction = d, component = comp, part = part, effect = ef, group = g,
        n_causal = sum(k & cz), n_noncausal = sum(k & !cz), mean_causal = mean(E[[ef]][k & cz]), mean_noncausal = mean(E[[ef]][k & !cz]),
        diff = w[["diff"]], ci_lo = w[["lo"]], ci_hi = w[["hi"]], t = w[["t"]], p = w[["p"]], row.names = NULL) }
  }
  do.call(rbind, out)
}

add_up <- function(X) {   # largest violation of: components and parts add up to the total
  v <- 0
  for (d in DIRS) { tot <- effects_A(comp_matrix(X$S, d, "total", "all"))$ends
    v <- max(v, abs(Reduce(`+`, lapply(LETTERS[1:4], function(s) effects_A(comp_matrix(X$S, d, s, "all"))$ends)) - tot),
             abs(Reduce(`+`, lapply(PARTS, function(q) effects_A(comp_matrix(X$S, d, "total", q))$ends)) - tot),
             abs(effects_A(comp_matrix(X$S, d, "A", "all"))$ends + effects_A(comp_matrix(X$S, d, "others", "all"))$ends - tot)) }
  v
}

plot_decomp <- function(tab, models, pdf_file) {
  pdf(pdf_file, width = 12, height = 4.8)
  panel <- function(xs, lab, what, sel, main) {  # xs: x, direction; lab: tick labels; what: under the direction
    lim <- range(c(sel$ci_lo, sel$ci_hi, 0))
    plot(NA, xlim = c(0.4, max(xs$x) + 0.6), ylim = lim, xaxt = "n", xlab = "", ylab = "causal - non-causal  [log P per token]", main = main, cex.main = 1)
    abline(h = 0, col = "grey60"); axis(1, xs$x, lab, tick = FALSE, cex.axis = 0.9, gap.axis = -1)
    for (d in unique(xs$direction)) mtext(paste0("log P ", d, ": ", what), side = 1, line = 2.4, at = mean(xs$x[xs$direction == d]), cex = 0.75)
    abline(v = mean(c(max(xs$x[xs$direction == "l2r"]), min(xs$x[xs$direction == "r2l"]))), col = "grey85")
  }
  for (pg in 1:2) {
    op <- par(mfrow = c(1, length(models)), mar = c(5, 4.5, 3, 1), oma = c(2.5, 0, 1.8, 0))
    for (m in models) {
      if (pg == 1) {
        xs <- expand.grid(comp = c("A", "B", "C", "D", "total"), direction = c("l2r", "r2l"), stringsAsFactors = FALSE)
        xs$x <- seq_len(nrow(xs)) + (xs$direction == "r2l") * 0.8
        sel <- tab[tab$model == m & tab$effect == "ends" & tab$part == "all" & tab$component %in% xs$comp & tab$direction %in% c("l2r", "r2l") & tab$group %in% SETS, ]
        sel$x <- xs$x[match(paste(sel$component, sel$direction), paste(xs$comp, xs$direction))]
        panel(xs, xs$comp, "tokens of", sel, m)
      } else {
        xs <- expand.grid(part = PARTS, direction = c("l2r", "r2l"), stringsAsFactors = FALSE)
        xs$x <- seq_len(nrow(xs)) + (xs$direction == "r2l") * 0.8
        sel <- tab[tab$model == m & tab$effect == "ends" & tab$component == "A" & tab$part %in% PARTS & tab$direction %in% c("l2r", "r2l") & tab$group %in% SETS, ]
        sel$x <- xs$x[match(paste(sel$part, sel$direction), paste(xs$part, xs$direction))]
        panel(xs, xs$part, "A's tokens", sel, m)
      }
      for (j in seq_along(SETS)) { r <- sel[sel$group == SETS[j], ]; x <- r$x + (j - 2) * 0.2
        segments(x, r$ci_lo, x, r$ci_hi, col = SET_COL[SETS[j]], lwd = 2); points(x, r$diff, pch = SET_PCH[SETS[j]], col = SET_COL[SETS[j]], cex = 1.2) }
    }
    mtext(if (pg == 1) "Sentence A at either end rather than in the middle: which sentence's tokens carry the causal - non-causal difference (mean, 95% CI)"
          else "The same, A's own tokens only: first token, first and second half of the tokens in between, last token (mean, 95% CI)",
          side = 3, outer = TRUE, line = 0.4, cex = 0.85)
    par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE); plot.new()
    legend("bottom", legend = SET_LAB, col = SET_COL, pch = SET_PCH, lwd = 2, horiz = TRUE, bty = "n", cex = 0.9)
    par(op)
  }
  invisible(dev.off())
}

# ------------------------------------------------------------------ selftest --
selftest_decomp <- function() {
  set.seed(3); n <- 400; ns <- c(5L, 7L, 6L, 8L); Tn <- sum(ns)
  cz <- rep(c(TRUE, FALSE), each = n / 2)
  rows <- list()
  for (i in 1:n) {
    base <- array(rnorm(24 * 4 * 8, -2, 0.3), c(24, 4, 8))                        # arrangement x sentence x (l2r 4 parts, r2l 4 parts)
    if (cz[i]) base[pos_of[, 1] %in% c(1, 4), 1, 8] <- base[pos_of[, 1] %in% c(1, 4), 1, 8] + 0.4   # r2l, A's last token, A at an end
    dim(base) <- c(96, 8)
    rows[[i]] <- data.frame(corpus = "Fable5", corpus_set = "sagawa", generator = "Fable5", category = ifelse(cz[i], "causal", "noncausal"),
                            index = i, T = Tn, order = rep(PT$labels, 4), sentence = rep(LETTERS[1:4], each = 24),
                            pos = as.vector(pos_of), ntok = rep(ns, each = 24), base, stringsAsFactors = FALSE)
  }
  B <- do.call(rbind, rows); names(B)[11:18] <- c(paste0("l2r_", PARTS), paste0("r2l_", PARTS))
  B <- B[sample(nrow(B)), ]                                                       # make_arrays must sort
  X <- make_arrays(B)
  tb <- decomp_table("t", X, list(all = rep(TRUE, n)))
  g <- function(d, comp, part = "all", ef = "ends", col = "diff") tb[tb$direction == d & tb$component == comp & tb$part == part & tb$effect == ef, col]
  ok <- c(
    add_up       = add_up(X) < 1e-12,
    planted_own  = g("r2l", "A", col = "t") > 5 && abs(g("r2l", "A") - 0.4 / Tn) < 0.25 * 0.4 / Tn,
    planted_part = g("r2l", "A", "last", col = "t") > 5 && all(abs(sapply(c("first", "early", "late"), function(q) g("r2l", "A", q, col = "t"))) < 3.5),
    others_zero  = abs(g("r2l", "others", col = "t")) < 3.5 && abs(g("l2r", "A", col = "t")) < 3.5,
    sigma_sign   = g("sigma", "A", col = "t") < -5 && abs(g("sigma", "total") - (g("l2r", "total") - g("r2l", "total"))) < 1e-12,
    first_last   = g("r2l", "A", ef = "first", col = "t") > 3 && g("r2l", "A", ef = "last", col = "t") > 3,
    ntok         = all(X$ntok[1, ] == ns) && nrow(X$meta) == n)
  print(ok); if (!all(ok)) quit(status = 1); cat("selftest OK\n")
}

# ---------------------------------------------------------------------- main --
main_decomp <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  if ("--selftest" %in% a) return(selftest_decomp())
  arg <- function(k, def) { i <- match(k, a); if (is.na(i)) def else a[i + 1] }
  outdir <- arg("--out", file.path(PCA24, "out", "sigblk")); bf <- arg("--blocks", file.path(outdir, "blocks.tsv.gz"))
  dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
  sink(file.path(outdir, "decomp_log.txt"), split = TRUE)
  cat("pca24_sigblk_decomp.R  ", format(Sys.time()), "\nblocks:", sub(paste0(normalizePath(REPO), "/"), "", normalizePath(bf), fixed = TRUE), " md5", unname(tools::md5sum(bf)), "\n\n")
  selftest_decomp()
  Ball <- read.delim(gzfile(bf), stringsAsFactors = FALSE)
  models <- intersect(names(MODEL_ROW_D), unique(Ball$model)); tabs <- list(); nts <- list()
  cmpf <- file.path(outdir, "compare.tsv"); cmp <- if (file.exists(cmpf)) read.delim(cmpf, stringsAsFactors = FALSE) else NULL
  for (m in models) {
    X <- make_arrays(Ball[Ball$model == m, ])
    gens <- sort(unique(X$meta$generator), method = "radix")
    groups <- c(list(all = rep(TRUE, nrow(X$meta))), setNames(lapply(SETS, function(cs) X$meta$corpus_set == cs), SETS),
                setNames(lapply(gens, function(g) X$meta$generator == g), paste0("gen:", gens)))
    cat(sprintf("\n== %s: %d texts (causal %d, non-causal %d); components add up to the total within %.1e\n",
                m, nrow(X$meta), sum(X$meta$category == "causal"), sum(X$meta$category != "causal"), add_up(X)))
    tabs[[m]] <- decomp_table(m, X, groups)
    tot <- tabs[[m]][tabs[[m]]$direction == "r2l" & tabs[[m]]$component == "total" & tabs[[m]]$part == "all" & tabs[[m]]$effect == "ends" & tabs[[m]]$group == "all", ]
    if (!is.null(cmp) && m %in% cmp$model) {
      cr <- cmp[cmp$model == m, ]
      cat(sprintf("  r2l total from the token values %+.5f (t %+.2f); in check.txt %+.5f (t %+.2f)%s\n", tot$diff, tot$t, cr$endsA_r2l_new, cr$endsA_r2l_new_t,
                  if (cr$in_blocks < cr$n_new) sprintf("  [%d text(s) not in blocks.tsv.gz]", cr$n_new - cr$in_blocks) else ""))
    }
    W <- X$ntok; cz <- X$meta$category == "causal"
    nts[[m]] <- do.call(rbind, lapply(c("all", SETS), function(g) { k <- if (g == "all") rep(TRUE, nrow(W)) else X$meta$corpus_set == g
      data.frame(model = m, group = g, class = c("causal", "noncausal"),
                 rbind(colMeans(W[k & cz, , drop = FALSE]), colMeans(W[k & !cz, , drop = FALSE])), T = c(mean(X$meta$T[k & cz]), mean(X$meta$T[k & !cz]))) }))
  }
  tab <- do.call(rbind, tabs); write_tsv(tab, file.path(outdir, "decomp.tsv")); nt <- do.call(rbind, nts)
  op <- options(width = 220, digits = 3)
  fmt <- function(x) sprintf("%+.4f (t %+5.1f)", x$diff, x$t)
  grid <- function(sel, rows, cols, rv, cv) { M <- sapply(cols, function(cc) sapply(rows, function(rr) { x <- sel[sel[[rv]] == rr & sel[[cv]] == cc, ]
    if (nrow(x) == 1) fmt(x) else "" })); M <- matrix(M, length(rows), dimnames = list(rows, cols)); print(noquote(M)) }
  cat("\n== 1. ends of A, causal - non-causal, all corpora: direction x component ==\n")
  for (m in models) { cat("\n", m, "\n"); grid(tab[tab$model == m & tab$effect == "ends" & tab$part == "all" & tab$group == "all", ], DIRS, COMPS, "direction", "component") }
  cat("\n== 1b. the same by corpus set (r2l and l2r; components A, others, total) ==\n")
  pr(tab[tab$effect == "ends" & tab$part == "all" & tab$group %in% SETS & tab$direction %in% c("l2r", "r2l") & tab$component %in% c("A", "others", "total"),
         c("model", "direction", "component", "group", "mean_causal", "mean_noncausal", "diff", "t", "p")])
  cat("\n== 2. first, last, first_minus_last of A, all corpora: component (rows) for l2r and r2l ==\n")
  for (m in models) for (d in c("l2r", "r2l")) { cat("\n", m, d, "\n")
    grid(tab[tab$model == m & tab$direction == d & tab$part == "all" & tab$group == "all", ], COMPS, EFFECTS, "component", "effect") }
  cat("\n== 3. A's own tokens by part, all corpora: ends / first / last ==\n")
  for (m in models) for (d in c("l2r", "r2l")) { cat("\n", m, d, "\n")
    grid(tab[tab$model == m & tab$direction == d & tab$component == "A" & tab$group == "all", ], c(PARTS, "all"), EFFECTS, "part", "effect") }
  cat("\n== 4. r2l ends of A by generator: own tokens (A), the others, total ==\n")
  g4 <- tab[tab$direction == "r2l" & tab$effect == "ends" & tab$part == "all" & grepl("^gen:", tab$group) & tab$component %in% c("A", "others", "total"), ]
  pr(g4[, c("model", "group", "component", "n_causal", "n_noncausal", "diff", "t", "p")])
  for (m in models) for (cc in c("A", "others", "total")) { x <- g4[g4$model == m & g4$component == cc, ]
    cat(sprintf("  %s %-6s positive in %d of %d generators\n", m, cc, sum(x$diff > 0), nrow(x))) }
  cat("\n== 5. tokens per sentence (written order) and T ==\n"); pr(nt)
  options(op)
  plot_decomp(tab, models, file.path(outdir, "decomp_A.pdf"))
  cat("\nwritten:", paste(c("decomp.tsv", "decomp_log.txt", "decomp_A.pdf"), collapse = ", "), "\n")
  sink()
}
MODEL_ROW_D <- c("LLaDA-8B-Base" = 1, "iLLaDA-8B-Base" = 2, "bert-base-uncased" = 3)

if (sys.nframe() == 0) main_decomp()
