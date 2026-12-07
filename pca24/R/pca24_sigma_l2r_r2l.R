#!/usr/bin/env Rscript
# pca24_sigma_l2r_r2l.R
#   Which assembly direction carries the ends-minus-middle effect of sentence A found by
#   pca24_sigma_direction.R?  sigma(pi) = [log P_l2r(pi) - log P_r2l(pi)] / T, and block_sigma_fb.py
#   stored ll_l2r and ll_r2l for every arrangement, so no new model run is needed.
#
#   Per text and per token: l2r(pi) = ll_l2r / T, r2l(pi) = ll_r2l / T, sigma = l2r - r2l,
#   mean = (l2r + r2l) / 2 (the log P used for Delta in delta_from_sigfb.py).
#   For every sentence i and quantity Q:
#     first  = mean Q over the 6 orders with i in position 1 - mean over the 12 with i in 2 or 3
#     last   = same with position 4
#     ends   = (first + last) / 2  (= ends-minus-middle of pca24_sigma_direction.R)
#   ends(sigma) = ends(l2r) - ends(r2l) exactly.
#     first_minus_last = first - last  (the preference for i in front rather than at the back)
#   For an ideal model log P_l2r = log P_r2l = log P(text) (two exact factorizations of one joint), so
#   sigma measures only how far the two assembly orders disagree. A preference that both directions
#   share, e.g. for the causal placement of a sentence, cancels in sigma.
#   Causal vs non-causal: Welch t, by corpus set (Ref. [1] / graph-defined Claude-Gemini / ChatGPT)
#   and by generator.
#
#   Output (OUTDIR): direction_effects.tsv (all sentences, quantities, groups), log.txt,
#                    direction_effects_A.pdf
# Usage:  Rscript R/pca24_sigma_l2r_r2l.R --vectors OUT_DIR_OF_PCA --out OUTDIR [--rows sigma_LLaDA,...]
#         Rscript R/pca24_sigma_l2r_r2l.R --selftest

get_script_dir <- function() {
  a <- commandArgs(trailingOnly = FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)])
  if (length(f)) dirname(normalizePath(f)) else getwd()
}
if (!exists("PCA24_R_DIR")) PCA24_R_DIR <- get_script_dir()
source(file.path(PCA24_R_DIR, "pca24_sigma_direction.R"))   # pos_of, welch, SETS, SET_COL, build_meta, ... (main guarded)

QTY <- c("l2r", "r2l", "sigma", "mean")
POSN <- c(first = 1, last = 4)

# per text: l2r, r2l (n x 24, per token) from block_sigma_fb.py records
extract_dirs <- function(files, meta) {
  K <- PT$keys; rows <- list(); L2 <- list(); R2 <- list(); lg <- character()
  chk <- 0; nbad <- 0; ncmp <- 0
  for (f in files) {
    d <- read_json_py(f); corpus <- corpus_of_file(f)
    if (is.na(CORPUS_SET(corpus))) { lg <- c(lg, paste("  ignored (unknown corpus):", f)); next }
    pv <- if (!is.null(d$records[[1]]$prefix_space)) d$records[[1]]$prefix_space else NA
    lg <- c(lg, sprintf("  %s  md5 %s  records %d  prefix_space %s", sub(paste0(REPO, "/"), "", f, fixed = TRUE),
                        unname(tools::md5sum(f)), length(d$records), as.character(pv)))
    for (r in d$records) {
      key <- paste(corpus, r$category, r$index, sep = "|")
      if (is.null(r$perms) || !identical(as.integer(r$n_blocks), 4L) || !all(K %in% names(r$perms)) || isTRUE(r$degenerate)) next
      Tk <- as.numeric(r$T)
      l2 <- vapply(K, function(k) as.numeric(r$perms[[k]]$ll_l2r), 0)
      r2 <- vapply(K, function(k) as.numeric(r$perms[[k]]$ll_r2l), 0)
      sg <- vapply(K, function(k) as.numeric(r$perms[[k]]$sigma_fb), 0)
      chk <- max(chk, max(abs((l2 - r2) / Tk - sg)))
      mi <- match(key, meta$key); if (is.na(mi)) stop("record ", key, " in ", f, " is not in the corpus metadata")
      if (!is.null(r$text)) { ncmp <- ncmp + 1; if (trimws(r$text) != trimws(meta$text[mi])) nbad <- nbad + 1 }
      rows[[length(rows) + 1]] <- data.frame(key = key, corpus = corpus, corpus_set = meta$corpus_set[mi], generator = meta$generator[mi],
                                             category = r$category, index = as.integer(r$index), T = Tk, stringsAsFactors = FALSE)
      L2[[length(L2) + 1]] <- l2 / Tk; R2[[length(R2) + 1]] <- r2 / Tk
    }
  }
  if (nbad > 0) stop(nbad, " records whose text differs from the corpus file")
  M <- do.call(rbind, rows); if (anyDuplicated(M$key)) stop("the same text appears twice")
  l2 <- do.call(rbind, L2); r2 <- do.call(rbind, R2); colnames(l2) <- colnames(r2) <- PT$labels
  lg <- c(lg, sprintf("  check: max |(ll_l2r - ll_r2l)/T - sigma_fb| %.2e;  text of %d records identical to the corpus files", chk, ncmp))
  list(meta = M, l2r = l2, r2l = r2, log = lg, chk = chk)
}

# per text, per sentence: first-minus-middle and last-minus-middle of a 24-column matrix
pos_effects <- function(Q) {
  mid <- sapply(1:4, function(i) rowMeans(Q[, pos_of[, i] %in% c(2, 3), drop = FALSE]))
  lapply(POSN, function(p) sapply(1:4, function(i) rowMeans(Q[, pos_of[, i] == p, drop = FALSE])) - mid)
}

direction_table <- function(row, D, groups) {
  cz <- D$meta$category == "causal"
  Q <- list(l2r = D$l2r, r2l = D$r2l, sigma = D$l2r - D$r2l, mean = (D$l2r + D$r2l) / 2)
  eff <- list()
  for (q in QTY) { pe <- pos_effects(Q[[q]])
    eff[[paste(q, "first", sep = ":")]] <- pe$first; eff[[paste(q, "last", sep = ":")]] <- pe$last
    eff[[paste(q, "ends", sep = ":")]] <- (pe$first + pe$last) / 2
    eff[[paste(q, "first_minus_last", sep = ":")]] <- pe$first - pe$last }
  do.call(rbind, lapply(names(eff), function(e) do.call(rbind, lapply(names(groups), function(g) {
    k <- groups[[g]]; if (sum(k & cz) < 2 || sum(k & !cz) < 2) return(NULL)
    do.call(rbind, lapply(1:4, function(i) { w <- welch(eff[[e]][k & cz, i], eff[[e]][k & !cz, i])
      data.frame(source = row, quantity = sub(":.*", "", e), effect = sub(".*:", "", e), group = g, sentence = LETTERS[i],
                 n_causal = sum(k & cz), n_noncausal = sum(k & !cz),
                 mean_causal = mean(eff[[e]][k & cz, i]), mean_noncausal = mean(eff[[e]][k & !cz, i]),
                 diff = w[["diff"]], ci_lo = w[["lo"]], ci_hi = w[["hi"]], t = w[["t"]], p = w[["p"]], row.names = NULL) }))
  }))))
}

plot_A <- function(tab, rows, pdf_file) {
  pdf(pdf_file, width = 11, height = 4.6)
  op <- par(mfrow = c(1, length(rows)), mar = c(5.5, 4.5, 3, 1), oma = c(2.5, 0, 1.5, 0))
  qs <- c("l2r", "r2l", "sigma"); sub <- tab[tab$sentence == "A" & tab$effect == "ends" & tab$quantity %in% qs & tab$group %in% SETS & tab$source %in% rows, ]
  lim <- range(c(sub$ci_lo, sub$ci_hi, 0))
  for (s in rows) {
    plot(NA, xlim = c(0.5, 3.5), ylim = lim, xaxt = "n", xlab = "", ylab = "causal - non-causal  [log P per token]", main = s, cex.main = 1)
    abline(h = 0, col = "grey60"); axis(1, 1:3, c("log P l2r", "log P r2l", "sigma\n(= l2r - r2l)"), tick = FALSE, padj = 0.5)
    for (j in seq_along(SETS)) { r <- sub[sub$source == s & sub$group == SETS[j], ]; x <- match(r$quantity, qs) + (j - 2) * 0.18
      segments(x, r$ci_lo, x, r$ci_hi, col = SET_COL[SETS[j]], lwd = 2); points(x, r$diff, pch = SET_PCH[SETS[j]], col = SET_COL[SETS[j]], cex = 1.3) }
  }
  mtext("Sentence A at either end rather than in the middle: causal minus non-causal, mean and 95% CI", side = 3, outer = TRUE, line = 0.2, cex = 0.85)
  par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE); plot.new()
  legend("bottom", legend = SET_LAB, col = SET_COL, pch = SET_PCH, lwd = 2, horiz = TRUE, bty = "n", cex = 0.9)
  par(op); invisible(dev.off())
}

selftest_dirs <- function() {
  set.seed(11); n <- 400; cz <- rep(c(TRUE, FALSE), each = n / 2)
  base <- matrix(rnorm(n * 24, sd = 0.1), n, 24) + outer(rnorm(n, -2.5, 0.2), rep(1, 24))
  l2 <- base + matrix(rnorm(n * 24, sd = 0.05), n, 24); r2 <- base + matrix(rnorm(n * 24, sd = 0.05), n, 24)
  l2[cz, ] <- l2[cz, ] - rep(0.05 * (pos_of[, 1] == 1), each = n / 2)        # causal: l2r lower when A is read first
  D <- list(meta = data.frame(category = ifelse(cz, "causal", "noncausal")), l2r = l2, r2l = r2)
  tb <- direction_table("t", D, list(all = rep(TRUE, n)))
  g <- function(q, e, i = "A", col = "diff") tb[tb$quantity == q & tb$effect == e & tb$sentence == i, col]
  ok <- c(
    ends_identity  = abs(g("sigma", "ends") - (g("l2r", "ends") - g("r2l", "ends"))) < 1e-12,
    fml_identity   = abs(g("sigma", "first_minus_last") - (g("l2r", "first_minus_last") - g("r2l", "first_minus_last"))) < 1e-12,
    mean_identity  = abs(g("mean", "ends") - (g("l2r", "ends") + g("r2l", "ends")) / 2) < 1e-12,
    planted_l2r    = g("l2r", "first", col = "t") < -5 && abs(g("l2r", "first") + 0.05) < 0.015,
    planted_r2l_0  = abs(g("r2l", "first", col = "t")) < 3 && abs(g("r2l", "last", col = "t")) < 3,
    planted_sigma  = g("sigma", "ends", col = "t") < -3 && abs(g("sigma", "ends") + 0.025) < 0.01)
  # extraction from a block_sigma_fb.py-style file
  tf <- tempfile(fileext = ".json"); dir.create(td <- tempfile()); f <- file.path(td, "sigfb_X__Fable5__0-1.json")
  mk <- function(i) list(category = "causal", index = i, T = 10, n_blocks = 4, degenerate = FALSE, prefix_space = TRUE,
                         perms = setNames(lapply(1:24, function(k) list(ll_l2r = -20 - k, ll_r2l = -21 - 2 * k, sigma_fb = (1 + k) / 10)), PT$keys))
  writeLines(jsonlite::toJSON(list(records = list(mk(0), mk(1))), auto_unbox = TRUE, digits = NA), f)
  meta <- data.frame(key = c("Fable5|causal|0", "Fable5|causal|1"), corpus_set = "sagawa", generator = "Fable5", text = "x", stringsAsFactors = FALSE)
  e <- extract_dirs(f, meta)
  ok["extract"] <- nrow(e$l2r) == 2 && abs(e$l2r[1, PT$labels[3]] - (-23 / 10)) < 1e-12 && abs(e$r2l[2, PT$labels[24]] - (-69 / 10)) < 1e-12 && e$chk < 1e-12
  print(ok); if (!all(ok)) quit(status = 1); cat("selftest OK\n")
}

main_l2r <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  if ("--selftest" %in% a) return(selftest_dirs())
  arg <- function(k, def) { i <- match(k, a); if (is.na(i)) def else a[i + 1] }
  vec <- arg("--vectors", NA); outdir <- arg("--out", file.path(PCA24, "out", "sigma_l2r_r2l"))
  rows <- strsplit(arg("--rows", "sigma_LLaDA,sigma_iLLaDA,sigma_bert-base"), ",")[[1]]
  dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
  sink(file.path(outdir, "log.txt"), split = TRUE)
  cat("pca24_sigma_l2r_r2l.R  ", format(Sys.time()), "\nrepository:", REPO, "\n\n")
  selftest_dirs()
  src <- read_sources(); meta <- build_meta(); tabs <- list()
  for (row in rows) {
    s <- src[src$name == row, ]; if (nrow(s) != 1) stop("row ", row, " not in sources.tsv")
    files <- source_files(s); cat(sprintf("\n== %s (%s), %d files\n", row, s$evaluator, length(files)))
    D <- extract_dirs(files, meta); cat(D$log, sep = "\n")
    if (!is.na(vec)) {                                  # the same sigma as the PCA input
      v <- read.delim(gzfile(file.path(vec, row, "vectors.tsv.gz")), stringsAsFactors = FALSE, check.names = FALSE)
      kv <- paste(v$corpus, v$category, v$index, sep = "|"); m <- match(kv, D$meta$key)
      if (anyNA(m) || length(kv) != nrow(D$meta)) stop(row, ": texts differ from ", vec)
      dmax <- max(abs(as.matrix(v[, PT$labels]) - (D$l2r - D$r2l)[m, ]))
      cat(sprintf("  check: %d texts, the same as %s/%s/vectors.tsv.gz (md5 %s); max |sigma - (l2r - r2l)| %.2e\n",
                  nrow(v), vec, row, tools::md5sum(file.path(vec, row, "vectors.tsv.gz")), dmax))
      if (dmax > 1e-6) stop("sigma differs from the PCA input")
    }
    gens <- sort(unique(D$meta$generator), method = "radix")
    groups <- c(list(all = rep(TRUE, nrow(D$meta))), setNames(lapply(SETS, function(cs) D$meta$corpus_set == cs), SETS),
                setNames(lapply(gens, function(g) D$meta$generator == g), paste0("gen:", gens)))
    tabs[[row]] <- direction_table(row, D, groups)
  }
  tab <- do.call(rbind, tabs); write_tsv(tab, file.path(outdir, "direction_effects.tsv"))
  op <- options(width = 220, digits = 3)
  sh <- function(q, e, gs = c("all", SETS), i = "A") tab[tab$quantity %in% q & tab$effect %in% e & tab$group %in% gs & tab$sentence %in% i,
                                                         c("source", "group", "sentence", "quantity", "effect", "mean_causal", "mean_noncausal", "diff", "t", "p")]
  cat("\n== 1. sentence A, all corpora: causal - non-causal of first / last (vs middle), ends = (first + last)/2, first - last ==\n")
  for (row in rows) {
    cat(sprintf("\n%s\n", row)); r <- tab[tab$source == row & tab$sentence == "A" & tab$group == "all", ]
    M <- sapply(c("first", "last", "ends", "first_minus_last"), function(e) sapply(QTY, function(q) {
      x <- r[r$quantity == q & r$effect == e, ]; sprintf("%+.4f (t %+5.1f)", x$diff, x$t) }))
    print(noquote(M)) }
  cat("\n== 2. sentence A, ends and first - last, by corpus set ==\n")
  pr(sh(QTY, c("ends", "first_minus_last"), SETS))
  cat("\n== 3. sentence A, first and last (vs middle), by corpus set ==\n"); pr(sh(c("l2r", "r2l"), c("first", "last"), SETS))
  cat("\n== 4. all sentences, ends rather than middle, all corpora ==\n"); pr(sh(QTY, "ends", "all", LETTERS[1:4]))
  cat("\n== 5. sentence A, ends rather than middle, by generator ==\n")
  pr(tab[tab$sentence == "A" & tab$effect == "ends" & tab$quantity %in% c("l2r", "r2l", "sigma") & grepl("^gen:", tab$group),
         c("source", "group", "quantity", "n_causal", "n_noncausal", "diff", "t", "p")])
  options(op)
  plot_A(tab, rows, file.path(outdir, "direction_effects_A.pdf"))
  cat("\nwritten:", paste(list.files(outdir), collapse = ", "), "\n")
  sink()
}

if (sys.nframe() == 0) main_l2r()
