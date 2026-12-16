#!/usr/bin/env Rscript
# =============================================================================
# pca24_overlap.R -- word overlap between the sentences of a written text, as a
# control for the adjacency effects
#
# The consecutive-pair contrast of the language models (pca24_meanlogp.R,
# pca24_arlogp.R) says that, in causal texts, an arrangement is more likely when
# the pairs AB, BC and CD stand next to each other.  The simplest alternative
# explanation is word repetition: in a causal chain the result of one sentence
# is named again in the next sentence.  This script measures that repetition
# from the written text alone, without any language model, and asks how much of
# the language models' contrast it accounts for.
#
# Definitions (fixed 2026-12-07, after a quick check of one variant on the same
# texts: the overlap contrast separated the groups with AUC 0.63 over all
# corpora and 0.99 on the ChatGPT corpus; so this analysis is exploratory):
#   sentences   the written text split after ".", "!" or "?" followed by one
#               space (the sentence character strings of the previous paper);
#               every text must give 4
#   words       lower-cased maximal runs of the letters a-z, of 2 letters or
#               more, minus the function words in FUNCTION_WORDS below
#   variant     "form": the words as they are; "stem": one ending removed
#               when 3 letters or more remain (-ing; -ed; -ies -> -y; -es after
#               s, x, z, ch, sh; -s but not -ss), see stem_of()
#   overlap     for each sentence pair, the Jaccard index of the two word sets
#               (shared words / words in either sentence)
#   overlap contrast  mean overlap of the consecutive pairs (AB, BC, CD) minus
#               mean overlap of the other pairs (AC, BD, AD) -- the same form
#               as the consecutive-pair contrast of the language models
# Analyses:
#   1. the overlap contrast (and each pair), causal vs non-causal: Welch t, AUC,
#      over all corpora, by corpus group and by generating large language model
#   2. against the language models' consecutive-pair contrast (raw part) for
#      m, l2r and sigma of LLaDA, iLLaDA and bert-base and for l (log P per
#      token) of the five autoregressive models: AUC of each; their
#      correlation over all texts and within causal and non-causal texts; the
#      AUC of the language-model contrast after the overlap contrast is
#      regressed out (lm(contrast ~ overlap * corpus group), residuals); and a
#      logistic regression of the label on both (standardized) + corpus group;
#      over all corpora, by corpus group and by generating large language model
#   3. the same comparison for the cyclic contrast (directed adjacency; word
#      overlap has no direction, so this is a check that it does not explain it)
# Texts in byte order of corpus|category|index; numbers in the tables to 10
# significant digits.  No new model computation.
#
# Output (--out, default pca24/out/overlap): overlap_effect.tsv,
#   versus_lm.tsv, overlap_per_text.tsv.gz, log.txt
# usage: Rscript R/pca24_overlap.R [--dir pca24/arlogp_run] [--out DIR] [--skip-ar]
#        Rscript R/pca24_overlap.R --selftest
# =============================================================================

get_script_dir <- function() {
  a <- commandArgs(trailingOnly = FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)])
  if (length(f)) dirname(normalizePath(f)) else getwd()
}
if (!exists("PCA24_R_DIR")) PCA24_R_DIR <- get_script_dir()
source(file.path(PCA24_R_DIR, "pca24_arlogp.R"))     # read_logp, AR_MODELS + pca24_meanlogp.R (PAIRS, CHAIN, adjacency_per_text, ROWS, round_df, ...)

FUNCTION_WORDS <- c(
  "a", "an", "the",
  "about", "above", "across", "after", "against", "along", "among", "around", "at", "before", "behind", "below", "beneath",
  "beside", "between", "beyond", "by", "down", "during", "for", "from", "in", "inside", "into", "near", "of", "off", "on",
  "onto", "out", "outside", "over", "past", "through", "throughout", "to", "toward", "towards", "under", "until", "up",
  "upon", "with", "within", "without",
  "and", "but", "or", "nor", "so", "yet", "as", "because", "if", "than", "that", "though", "while", "when", "whereas",
  "it", "its", "itself", "he", "him", "his", "she", "her", "hers", "they", "them", "their", "theirs", "this", "these",
  "those", "which", "who", "whom", "whose", "what", "there", "here", "some", "any", "each", "every", "all", "both", "few",
  "many", "much", "more", "most", "other", "another", "such", "no", "not", "one",
  "is", "are", "was", "were", "be", "been", "being", "am", "has", "have", "had", "do", "does", "did", "will", "would",
  "can", "could", "may", "might", "must", "shall", "should",
  "then", "also", "very", "just", "only", "again")
VARIANTS <- c("form", "stem")
OTHER <- setdiff(names(PAIRS), CHAIN)

split_sentences <- function(tx) {
  sp <- strsplit(trimws(tx), "(?<=[.!?]) ", perl = TRUE)
  bad <- which(lengths(sp) != 4); if (length(bad)) stop(length(bad), " texts do not split into 4 sentences, e.g. ", tx[bad[1]])
  sp
}
words_of <- function(s, variant) {
  w <- regmatches(tolower(s), gregexpr("[a-z]+", tolower(s)))[[1]]
  w <- w[nchar(w) >= 2 & !w %in% FUNCTION_WORDS]
  if (variant == "stem") w <- vapply(w, stem_of, "", USE.NAMES = FALSE)
  unique(w)
}
# one ending removed, keeping at least 3 letters: -ing, -ed, -ies -> -y, -es after s/x/z/ch/sh, -s (not -ss)
stem_of <- function(x) {
  cut <- function(k) if (nchar(x) - k >= 3) substr(x, 1, nchar(x) - k) else x
  if (endsWith(x, "ing")) return(cut(3))
  if (endsWith(x, "ed")) return(cut(2))
  if (endsWith(x, "ies") && nchar(x) >= 5) return(paste0(substr(x, 1, nchar(x) - 3), "y"))
  if (grepl("(s|x|z|ch|sh)es$", x)) return(cut(2))
  if (endsWith(x, "s") && !endsWith(x, "ss")) return(cut(1))
  x
}
jaccard <- function(a, b) { u <- length(union(a, b)); if (u == 0) 0 else length(intersect(a, b)) / u }
overlap_matrix <- function(sp, variant) {
  J <- t(vapply(sp, function(s) { W <- lapply(s, words_of, variant = variant)
    vapply(PAIRS, function(p) jaccard(W[[p[1]]], W[[p[2]]]), 0) }, numeric(length(PAIRS))))
  colnames(J) <- names(PAIRS)
  cbind(J, overlap_contrast = rowMeans(J[, CHAIN, drop = FALSE]) - rowMeans(J[, OTHER, drop = FALSE]))
}

groups_of <- function(v) {
  gens <- sort(unique(v$generator), method = "radix")
  c(list(all = rep(TRUE, nrow(v))), setNames(lapply(SETS, function(s) v$corpus_set == s), SETS),
    setNames(lapply(gens, function(g) v$generator == g), paste0("gen:", gens)))
}

effect_rows <- function(O, v, cz, variant) {
  G <- groups_of(v)
  do.call(rbind, lapply(names(G), function(g) { k <- G[[g]]; if (sum(k & cz) < 2 || sum(k & !cz) < 2) return(NULL)
    do.call(rbind, lapply(colnames(O), function(pp) { x <- O[, pp]
      w <- if (sd(x[k]) < 1e-12) c(diff = 0, lo = 0, hi = 0, t = NA, p = NA) else welch(x[k & cz], x[k & !cz])
      data.frame(variant = variant, part = pp, group = g, n_causal = sum(k & cz), n_noncausal = sum(k & !cz),
                 mean_causal = mean(x[k & cz]), mean_noncausal = mean(x[k & !cz]), diff = w[["diff"]], t = w[["t"]], p = w[["p"]],
                 AUC = auc_of(x[k], cz[k]), row.names = NULL) })) }))
}

# the language-model contrast y against the overlap contrast o, within each group
versus_rows <- function(model, quantity, contrast, y, o, v, cz, variant) {
  res <- resid(lm(y ~ o * factor(v$corpus_set)))
  G <- groups_of(v)
  do.call(rbind, lapply(names(G), function(g) { k <- G[[g]]
    d <- data.frame(y = cz[k], o = as.numeric(scale(o[k])), m = as.numeric(scale(y[k])), cs = factor(v$corpus_set[k]))
    f <- if (g == "all") y ~ o + m + cs else y ~ o + m
    z <- coef(summary(suppressWarnings(glm(f, binomial, d))))
    data.frame(model = model, quantity = quantity, contrast = contrast, variant = variant, group = g, n = sum(k),
               AUC_lm = auc_of(y[k], cz[k]), AUC_overlap = auc_of(o[k], cz[k]),
               cor_all = cor(y[k], o[k]), cor_causal = cor(y[k & cz], o[k & cz]), cor_noncausal = cor(y[k & !cz], o[k & !cz]),
               AUC_lm_overlap_removed = auc_of(res[k], cz[k]),
               z_overlap = z["o", "z value"], z_lm = z["m", "z value"], row.names = NULL) }))
}

cyclic_of <- function(X) rowSums(X[, c("ABCD", "BCDA", "CDAB", "DABC"), drop = FALSE]) - rowSums(X[, c("DCBA", "ADCB", "BADC", "CBAD"), drop = FALSE])

# ------------------------------------------------------------------ selftest --
selftest_ov <- function() {
  s <- "A heavy poplar trunk crashed down onto the fence of the cherry orchard."
  ok <- c(words_form = identical(words_of(s, "form"), c("heavy", "poplar", "trunk", "crashed", "fence", "cherry", "orchard")),
          words_stem = identical(words_of("Deer gnawed the trees and crashes, burying berries in glass.", "stem"),
                                 c("deer", "gnaw", "tree", "crash", "bury", "berry", "glass")),
          short_kept = identical(words_of("The bus stops.", "stem"), c("bus", "stop")),
          split_four = lengths(split_sentences("A b. C d! E f? G h."))[1] == 4,
          jaccard = abs(jaccard(c("a", "b", "c"), c("b", "c", "d")) - 0.5) < 1e-12)
  sp <- split_sentences(c("Wind hit the oak. The oak fell on the shed. The shed roof broke. Rain soaked the roof.",
                          "Wind hit the oak. A boy saw the shed. A cat sat. Rain fell."))
  O <- overlap_matrix(sp, "form")
  ok["chain_overlap"] <- abs(O[1, "overlap_contrast"] - 0.2) < 1e-12 && abs(O[1, "AC"]) < 1e-12 && abs(O[2, "overlap_contrast"]) < 1e-12
  set.seed(5); n <- 800; cz <- rep(c(TRUE, FALSE), each = n / 2)
  o <- rnorm(n) + 0.8 * cz; v <- data.frame(corpus_set = rep(SETS, length.out = n), generator = "g", stringsAsFactors = FALSE)
  y1 <- o + rnorm(n, sd = 0.2)                       # language-model contrast made of overlap only
  y2 <- rnorm(n) + 0.8 * cz                          # independent of overlap
  a1 <- versus_rows("t", "q", "c", y1, o, v, cz, "form"); a2 <- versus_rows("t", "q", "c", y2, o, v, cz, "form")
  ok["removed_when_overlap"] <- abs(a1$AUC_lm_overlap_removed[a1$group == "all"] - 0.5) < 0.06
  # regressing out a variable that itself differs between the groups also removes some of the group
  # difference of an independent contrast; the within-group correlations and z_lm show the independence
  ok["kept_when_independent"] <- a2$AUC_lm[1] - a2$AUC_lm_overlap_removed[1] < 0.05 && abs(a2$cor_causal[1]) < 0.15 &&
                                 abs(a2$cor_noncausal[1]) < 0.15 && a2$z_lm[1] > 5
  ok["tracks_when_overlap"] <- a1$cor_causal[1] > 0.9 && a1$cor_noncausal[1] > 0.9
  print(ok); if (!all(ok)) quit(status = 1); cat("selftest OK\n")
}

# ---------------------------------------------------------------------- main --
main_ov <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  if ("--selftest" %in% a) return(selftest_ov())
  arg <- function(k, def) { i <- match(k, a); if (is.na(i)) def else a[i + 1] }
  dir <- arg("--dir", file.path(PCA24, "arlogp_run")); outdir <- arg("--out", file.path(PCA24, "out", "overlap"))
  skip_ar <- "--skip-ar" %in% a
  dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
  sink(file.path(outdir, "log.txt"), split = TRUE)
  cat("pca24_overlap.R  ", format(Sys.time()), "\nautoregressive results:", if (skip_ar) "(skipped)" else sub(paste0(normalizePath(REPO), "/"), "", normalizePath(dir), fixed = TRUE), "\n\n")
  selftest_ov()
  meta <- build_meta(); src <- read_sources(); complete <- !skip_ar
  # overlap per text, all 1847 texts, in byte order of the key
  mk <- meta[order(meta$key, method = "radix"), ]; sp <- split_sentences(mk$text)
  OV <- setNames(lapply(VARIANTS, function(vr) { O <- overlap_matrix(sp, vr); rownames(O) <- mk$key; O }), VARIANTS)
  cat(sprintf("texts %d; mean number of words per sentence (form) %.2f\n", nrow(mk),
              mean(unlist(lapply(sp, function(s) lengths(lapply(s, words_of, variant = "form")))))))
  vm <- data.frame(key = mk$key, corpus_set = mk$corpus_set, generator = mk$generator, category = mk$category, stringsAsFactors = FALSE)
  eff <- do.call(rbind, lapply(VARIANTS, function(vr) effect_rows(OV[[vr]], vm, vm$category == "causal", vr)))
  # language models: (model, quantity) -> 24-column matrix with keys as row names
  Q <- list()
  for (m in names(ROWS)) { D <- extract_dirs(source_files(src[src$name == ROWS[[m]], ]), meta)
    L <- D$l2r; R <- D$r2l; colnames(L) <- colnames(R) <- PT$labels; rownames(L) <- rownames(R) <- D$meta$key
    Q[[paste(m, "m")]] <- (L + R) / 2; Q[[paste(m, "l2r")]] <- L; Q[[paste(m, "sigma")]] <- L - R }
  if (!skip_ar) for (tag in names(AR_MODELS)) {
    files <- sort(Sys.glob(file.path(dir, "results", sprintf("blkord_%s__*-*.json", tag))), method = "radix")
    if (!length(files)) { complete <- FALSE; cat("no autoregressive results for", tag, "\n"); next }
    Q[[paste(AR_MODELS[[tag]], "l")]] <- read_logp(files) }
  vs <- list()
  for (nm in names(Q)) {
    X <- Q[[nm]]; k <- intersect(mk$key, rownames(X))
    if (length(k) != nrow(mk)) { complete <- FALSE; cat(nm, ": ", length(k), " of ", nrow(mk), " texts\n", sep = "") }
    X <- X[k, PT$labels, drop = FALSE]; v <- vm[match(k, vm$key), ]; cz <- v$category == "causal"
    mq <- strsplit(nm, " ")[[1]]
    for (vr in VARIANTS) { o <- OV[[vr]][k, "overlap_contrast"]
      vs[[length(vs) + 1]] <- versus_rows(mq[1], mq[2], "consecutive_pair", adjacency_per_text(X)[, "chain_vs_other"], o, v, cz, vr)
      vs[[length(vs) + 1]] <- versus_rows(mq[1], mq[2], "cyclic", cyclic_of(X), o, v, cz, vr) }
  }
  vs <- do.call(rbind, vs)
  write_tsv(round_df(eff), file.path(outdir, "overlap_effect.tsv")); write_tsv(round_df(vs), file.path(outdir, "versus_lm.tsv"))
  per <- data.frame(key = mk$key, do.call(cbind, lapply(VARIANTS, function(vr) setNames(as.data.frame(OV[[vr]]), paste(vr, colnames(OV[[vr]]), sep = "_")))))
  gz <- gzfile(file.path(outdir, "overlap_per_text.tsv.gz"), "w"); write.table(round_df(per), gz, sep = "\t", quote = FALSE, row.names = FALSE); close(gz)
  op <- options(width = 200, digits = 3)
  cat("\n== 1. overlap contrast, causal vs non-causal ==\n")
  pr(eff[eff$part == "overlap_contrast" & eff$group %in% c("all", SETS), c("variant", "group", "mean_causal", "mean_noncausal", "diff", "t", "AUC")])
  cat("\n   by pair (form, all corpora):\n"); pr(eff[eff$variant == "form" & eff$group == "all", c("part", "mean_causal", "mean_noncausal", "diff", "t", "AUC")])
  cat("\n   by generating large language model (form):\n")
  pr(eff[eff$variant == "form" & eff$part == "overlap_contrast" & grepl("^gen:", eff$group), c("group", "n_causal", "n_noncausal", "diff", "t", "AUC")])
  for (ct in c("consecutive_pair", "cyclic")) {
    cat(sprintf("\n== %s. %s contrast of the language models against the overlap contrast (form) ==\n", if (ct == "cyclic") "3" else "2", ct))
    pr(vs[vs$contrast == ct & vs$variant == "form" & vs$group %in% c("all", SETS),
          c("model", "quantity", "group", "AUC_lm", "AUC_overlap", "cor_all", "cor_causal", "cor_noncausal", "AUC_lm_overlap_removed", "z_overlap", "z_lm")])
  }
  cat("\n   consecutive-pair contrast by generating large language model (form; m for the masked models, l for the autoregressive ones):\n")
  pr(vs[vs$contrast == "consecutive_pair" & vs$variant == "form" & vs$quantity %in% c("m", "l") & grepl("^gen:", vs$group),
        c("model", "group", "AUC_lm", "AUC_overlap", "cor_causal", "cor_noncausal", "AUC_lm_overlap_removed", "z_overlap", "z_lm")])
  cat("\n   the same, stem variant, all corpora:\n")
  pr(vs[vs$variant == "stem" & vs$group == "all", c("model", "quantity", "contrast", "AUC_lm", "AUC_overlap", "cor_all", "AUC_lm_overlap_removed", "z_overlap", "z_lm")])
  options(op)
  cat("\n", if (complete) "COMPLETE" else "NOT COMPLETE (autoregressive models missing or texts missing)", "\n")
  cat("written:", paste(list.files(outdir), collapse = ", "), "\n"); sink()
  if (!complete && !skip_ar) quit(status = 1)
}

if (sys.nframe() == 0) main_ov()
