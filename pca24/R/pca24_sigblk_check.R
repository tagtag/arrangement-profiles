#!/usr/bin/env Rscript
# =============================================================================
# pca24_sigblk_check.R -- checks the rerun of sigma that keeps every token's
# log P (pca24/sigblk: RunPod, block_sigma_fb.py --save-tokens) and writes the
# per-sentence sums that pca24_sigblk_decomp.R analyses
#
# The rerun uses the same code, setting (leading space, each arrangement
# re-tokenized) and precision as the stored sigma runs (sources.tsv rows
# sigma_LLaDA, sigma_iLLaDA, sigma_bert-base).  It only also writes, for every
# arrangement, the log-probability of each token in both assembly directions
# (tok_l2r, tok_r2l, in text order) and the number of tokens of each sentence
# block (ntok, in text order).
#
# Checks (STOP = the script stops; report = printed, the script goes on):
#   1. STOP   1847 texts per model (688 + 159 + 5 x 200), none twice, the
#             same texts as the corpus files, leading space, re-tokenized
#   2. STOP   per arrangement the token values add up to ll_l2r and ll_r2l
#             (|difference| < 1e-3) and sigma_fb = (ll_l2r - ll_r2l) / T
#   3. report four sentence blocks in every arrangement, and every sentence
#             has the same number of tokens in all 24 arrangements (no seam).
#             Texts that fail are left out of blocks.tsv.gz (counted here).
#   4. report against the stored run, per token and arrangement:
#             |ll_l2r/T new - stored|, the same for ll_r2l and sigma (max,
#             median, 99th percentile), and whether T is the same.  bfloat16 on
#             another GPU type is not bit-identical; CHECK if a median > 1e-2
#             or T differs.
#   5. report the effect of sentence A at either end rather than in the middle
#             (causal - non-causal, computed as in pca24_sigma_l2r_r2l.R) from
#             the new and the stored run side by side, and the correlation of
#             the per-text values of the r2l effect.
#
# Output (--out, default pca24/out/sigblk):
#   check.txt      this log
#   compare.tsv    checks 3-5, one row per model
#   blocks.tsv.gz  one row per model, text, arrangement and sentence: position
#                  (1-4), number of tokens, and the summed log P of the
#                  sentence's tokens in each direction, split into its first
#                  token, the first and the second half of the tokens in
#                  between, and its last token (l2r_first, l2r_early, l2r_late,
#                  l2r_last, r2l_first, ...).  T = tokens of the written text
#                  (sigma and the earlier analyses divide by it).
#
# usage: Rscript R/pca24_sigblk_check.R [--dir pca24/sigblk_run] [--out DIR]
#                [--models LLaDA-8B-Base,iLLaDA-8B-Base,bert-base-uncased]
#        Rscript R/pca24_sigblk_check.R --selftest
# =============================================================================

get_script_dir <- function() {
  a <- commandArgs(trailingOnly = FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)])
  if (length(f)) dirname(normalizePath(f)) else getwd()
}
if (!exists("PCA24_R_DIR")) PCA24_R_DIR <- get_script_dir()
source(file.path(PCA24_R_DIR, "pca24_sigma_l2r_r2l.R"))   # extract_dirs, pos_effects, direction_table, build_meta, PT, pos_of, ...

MODEL_ROW <- c("LLaDA-8B-Base" = "sigma_LLaDA", "iLLaDA-8B-Base" = "sigma_iLLaDA", "bert-base-uncased" = "sigma_bert-base")
N_EXPECT <- 1847
PARTS <- c("first", "early", "late", "last")
PART_COLS <- c(paste0("l2r_", PARTS), paste0("r2l_", PARTS))

# like read_json_py, but arrays of numbers become numeric vectors (much smaller in memory)
read_json_tok <- function(f) {
  txt <- paste(readLines(f, warn = FALSE), collapse = "\n")
  txt <- gsub("(?<=[:\\[,\\s])-?(NaN|Infinity)(?=\\s*[,\\]}])", "null", txt, perl = TRUE)
  jsonlite::fromJSON(txt, simplifyVector = TRUE, simplifyDataFrame = FALSE, simplifyMatrix = FALSE)
}

# log P of one sentence's tokens, split into: first token, first half of the
# tokens in between, second half, last token (a middle token, when there is
# one, counts half to each half).  The four numbers add up to sum(v).
part_sums <- function(v) {
  n <- length(v)
  if (n == 1) return(c(v, 0, 0, 0))
  inner <- v[-c(1, n)]; m <- length(inner); h <- m %/% 2
  early <- sum(inner[seq_len(h)]) + if (m %% 2 == 1) 0.5 * inner[h + 1] else 0
  c(v[1], early, sum(inner) - early, v[n])
}

# one record -> sums and the per-sentence parts (24 x 4 sentences x 8 parts)
proc_record <- function(r) {
  E <- r$perms[PT$keys]
  if (any(vapply(E, is.null, TRUE))) return(list(err = "not all 24 arrangements"))
  num <- function(f) vapply(E, function(e) as.numeric(e[[f]]), 0)
  l2 <- num("ll_l2r"); r2 <- num("ll_r2l"); sg <- num("sigma_fb"); Tk <- as.numeric(r$T)
  nt <- lapply(E, function(e) as.integer(e$ntok))
  lens_ok <- all(vapply(E, function(e) sum(e$ntok) == length(e$tok_l2r) && length(e$tok_l2r) == length(e$tok_r2l), TRUE))
  if (!lens_ok) return(list(err = "token counts do not match ntok"))
  dsum <- max(abs(vapply(E, function(e) sum(e$tok_l2r), 0) - l2), abs(vapply(E, function(e) sum(e$tok_r2l), 0) - r2))
  dsig <- max(abs((l2 - r2) / Tk - sg))
  four <- all(lengths(nt) == 4)
  ns <- if (four) t(vapply(1:24, function(k) nt[[k]][pos_of[k, ]], integer(4))) else NULL   # tokens of sentence s in order k
  seam_ok <- four && all(apply(ns, 2, function(x) all(x == x[1])))
  parts <- NULL
  if (seam_ok) {
    parts <- array(0, c(24, 4, 8), dimnames = list(PT$labels, LETTERS[1:4], PART_COLS))
    for (k in 1:24) {
      e <- E[[k]]; en <- cumsum(nt[[k]]); st <- en - nt[[k]] + 1
      for (j in 1:4) { s <- PT$perm[k, j] + 1; ix <- st[j]:en[j]
        parts[k, s, ] <- c(part_sums(e$tok_l2r[ix]), part_sums(e$tok_r2l[ix])) }
    }
  }
  list(err = NULL, l2r = l2, r2l = r2, T = Tk, dsum = dsum, dsig = dsig, four = four, seam_ok = seam_ok,
       ntok = if (seam_ok) ns[1, ] else NULL, parts = parts)
}

# all files of one model -> list(D = as extract_dirs, blocks = data.frame, stats, log)
read_sigblk <- function(files, meta) {
  rows <- list(); L2 <- list(); R2 <- list(); BL <- list(); lg <- character()
  st <- c(records = 0, dsum = 0, dsig = 0, not_four = 0, seam = 0, text_differs = 0, bad_setting = 0, excluded_like_stored = 0)
  for (f in files) {
    d <- read_json_tok(f); corpus <- corpus_of_file(f)
    if (is.na(CORPUS_SET(corpus))) stop("unknown corpus in file name: ", f)
    if (!isTRUE(d$meta$save_tokens)) stop("no token values in ", f)
    lg <- c(lg, sprintf("  %s  md5 %s  records %d", basename(f), unname(tools::md5sum(f)), length(d$records)))
    for (r in d$records) {
      st["records"] <- st["records"] + 1
      key <- paste(corpus, r$category, r$index, sep = "|"); mi <- match(key, meta$key)
      if (is.na(mi)) stop("record ", key, " in ", f, " is not in the corpus metadata")
      if (trimws(r$text) != trimws(meta$text[mi])) st["text_differs"] <- st["text_differs"] + 1
      if (!isTRUE(r$prefix_space) || !identical(r$rearrange, "text")) st["bad_setting"] <- st["bad_setting"] + 1
      p <- proc_record(r); if (!is.null(p$err)) stop(key, " in ", f, ": ", p$err)
      st["dsum"] <- max(st["dsum"], p$dsum); st["dsig"] <- max(st["dsig"], p$dsig)
      st["not_four"] <- st["not_four"] + !p$four; st["seam"] <- st["seam"] + (p$four && !p$seam_ok)
      rows[[length(rows) + 1]] <- data.frame(key = key, corpus = corpus, corpus_set = meta$corpus_set[mi], generator = meta$generator[mi],
                                             category = r$category, index = as.integer(r$index), T = p$T,
                                             n_blocks = as.integer(r$n_blocks), degenerate = isTRUE(r$degenerate),
                                             blocks_ok = p$seam_ok, stringsAsFactors = FALSE)
      L2[[length(L2) + 1]] <- p$l2r / p$T; R2[[length(R2) + 1]] <- p$r2l / p$T
      if (p$seam_ok) {
        pm <- p$parts; dim(pm) <- c(96, 8)                     # row = arrangement + 24 * (sentence - 1)
        BL[[length(BL) + 1]] <- data.frame(corpus = corpus, corpus_set = meta$corpus_set[mi], generator = meta$generator[mi],
          category = r$category, index = as.integer(r$index), T = p$T, order = rep(PT$labels, 4), sentence = rep(LETTERS[1:4], each = 24),
          pos = as.vector(pos_of), ntok = rep(p$ntok, each = 24), round(pm, 6), stringsAsFactors = FALSE)
      }
    }
  }
  M <- do.call(rbind, rows); l2 <- do.call(rbind, L2); r2 <- do.call(rbind, R2); colnames(l2) <- colnames(r2) <- PT$labels
  blocks <- if (length(BL)) do.call(rbind, BL) else NULL
  if (!is.null(blocks)) names(blocks)[11:18] <- PART_COLS
  keep <- M$n_blocks == 4 & !M$degenerate                    # the records extract_dirs uses for the stored run
  st["excluded_like_stored"] <- sum(!keep)
  list(D = list(meta = M[keep, ], l2r = l2[keep, , drop = FALSE], r2l = r2[keep, , drop = FALSE]),
       all_meta = M, blocks = blocks, stats = st, log = lg)
}

# check 4 and 5 for one model
compare_runs <- function(New, Old, model) {
  k <- intersect(New$meta$key, Old$meta$key); a <- match(k, New$meta$key); b <- match(k, Old$meta$key)
  q <- function(x) c(max = max(x), median = median(x), q99 = unname(quantile(x, 0.99)))
  dl <- q(abs(New$l2r[a, ] - Old$l2r[b, ])); dr <- q(abs(New$r2l[a, ] - Old$r2l[b, ]))
  ds <- q(abs((New$l2r - New$r2l)[a, ] - (Old$l2r - Old$r2l)[b, ]))
  endsA <- function(Q) { e <- pos_effects(Q); (e$first[, 1] + e$last[, 1]) / 2 }
  rho <- cor(endsA(New$r2l)[a], endsA(Old$r2l)[b])
  gr <- function(D) c(list(all = rep(TRUE, nrow(D$meta))), setNames(lapply(SETS, function(cs) D$meta$corpus_set == cs), SETS))
  tn <- direction_table("new", New, gr(New)); to <- direction_table("stored", Old, gr(Old))
  pick <- function(tb, qn) tb[tb$sentence == "A" & tb$effect == "ends" & tb$quantity == qn & tb$group == "all", ]
  side <- do.call(rbind, lapply(c("l2r", "r2l", "sigma"), function(qn) { x <- pick(tn, qn); y <- pick(to, qn)
    data.frame(quantity = qn, new_diff = x$diff, new_t = x$t, stored_diff = y$diff, stored_t = y$t) }))
  T_differs <- sum(New$meta$T[a] != Old$meta$T[b])
  list(row = data.frame(model = model, n_new = nrow(New$meta), n_stored = nrow(Old$meta), n_matched = length(k), T_differs = T_differs,
                        l2r_max = dl[["max"]], l2r_median = dl[["median"]], l2r_q99 = dl[["q99"]],
                        r2l_max = dr[["max"]], r2l_median = dr[["median"]], r2l_q99 = dr[["q99"]],
                        sigma_max = ds[["max"]], sigma_median = ds[["median"]], sigma_q99 = ds[["q99"]],
                        endsA_r2l_cor = rho,
                        endsA_r2l_new = side$new_diff[2], endsA_r2l_new_t = side$new_t[2],
                        endsA_r2l_stored = side$stored_diff[2], endsA_r2l_stored_t = side$stored_t[2],
                        verdict = if (T_differs == 0 && max(dl[["median"]], dr[["median"]]) < 1e-2) "ok" else "CHECK"),
       side = side, sets_new = tn, sets_old = to)
}

# ------------------------------------------------------------------ selftest --
selftest_sigblk <- function() {
  ok <- c()
  ps <- lapply(1:6, function(n) { v <- seq_len(n) * 1.5; list(v = v, p = part_sums(v)) })
  ok["parts_add_up"] <- all(vapply(ps, function(x) abs(sum(x$p) - sum(x$v)) < 1e-12, TRUE))
  ok["parts_n5"]     <- isTRUE(all.equal(part_sums(c(1, 2, 3, 4, 5)), c(1, 2 + 1.5, 1.5 + 4, 5)))
  ok["parts_n4"]     <- isTRUE(all.equal(part_sums(c(1, 2, 3, 4)), c(1, 2, 3, 4)))
  ok["parts_n2"]     <- isTRUE(all.equal(part_sums(c(1, 2)), c(1, 0, 0, 2)))
  # a synthetic record: sentence s has ns[s] tokens; token value encodes (sentence, token)
  set.seed(5); ns <- c(3L, 4L, 6L, 2L)
  mkrec <- function(i, cat, seam_break = FALSE) {
    perms <- list()
    for (k in 1:24) { p <- PT$perm[k, ] + 1; nt <- ns[p]
      tl <- unlist(lapply(p, function(s) -(s + seq_len(ns[s]) / 100)))           # l2r: -(s + j/100)
      tr <- unlist(lapply(p, function(s) -(10 * s + seq_len(ns[s]) / 100)))      # r2l: -(10 s + j/100)
      if (seam_break && k == 7) nt <- c(nt[1] - 1L, nt[2] + 1L, nt[3:4])
      perms[[PT$keys[k]]] <- list(sigma_fb = (sum(tl) - sum(tr)) / sum(ns), ll_l2r = sum(tl), ll_r2l = sum(tr),
                                  ntok = nt, tok_l2r = tl, tok_r2l = tr) }
    list(category = cat, index = i, text = "x", T = sum(ns), n_blocks = 4, degenerate = FALSE, prefix_space = TRUE, rearrange = "text", perms = perms)
  }
  td <- tempfile(); dir.create(td); f <- file.path(td, "sigfb_X__Fable5__0-1.json")
  writeLines(jsonlite::toJSON(list(meta = list(save_tokens = TRUE),
                                   records = list(mkrec(0, "causal"), mkrec(1, "noncausal"), mkrec(2, "causal", seam_break = TRUE))),
                              auto_unbox = TRUE, digits = NA), f)
  meta <- data.frame(key = paste0("Fable5|", c("causal", "noncausal", "causal"), "|", 0:2), corpus_set = "sagawa", generator = "Fable5", text = "x", stringsAsFactors = FALSE)
  R <- read_sigblk(f, meta); B <- R$blocks
  ok["read_sums"]   <- R$stats[["dsum"]] < 1e-9 && R$stats[["dsig"]] < 1e-12
  ok["seam_found"]  <- R$stats[["seam"]] == 1 && sum(R$all_meta$blocks_ok) == 2 && nrow(B) == 2 * 96
  ok["ntok"]        <- all(B$ntok == ns[match(B$sentence, LETTERS)])
  ok["pos"]         <- all(B$pos[B$order == "CABD"] == c(2, 3, 1, 4)) && all(B$pos[B$order == "DCBA"] == 4:1)
  # sentence C (s = 3, 6 tokens): l2r first = -3.01, early = -3.02 - 3.03, late = -3.04 - 3.05, last = -3.06, in every order
  c3 <- B[B$sentence == "C", ]
  ok["parts_C"]     <- all(abs(c3$l2r_first + 3.01) < 1e-9) && all(abs(c3$l2r_early + 6.05) < 1e-9) &&
                       all(abs(c3$l2r_late + 6.09) < 1e-9) && all(abs(c3$l2r_last + 3.06) < 1e-9) && all(abs(c3$r2l_last + 30.06) < 1e-9)
  ok["sum_rows"]    <- all(abs(rowSums(B[, PART_COLS[1:4]]) + (match(B$sentence, LETTERS) * B$ntok + B$ntok * (B$ntok + 1) / 200)) < 1e-9)
  ok["per_token"]   <- abs(R$D$l2r[1, "ABCD"] - sum(-(rep(1:4, ns) + unlist(lapply(ns, seq_len)) / 100)) / sum(ns)) < 1e-12
  print(ok); if (!all(ok)) quit(status = 1); cat("selftest OK\n")
}

# ---------------------------------------------------------------------- main --
main_sigblk_check <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  if ("--selftest" %in% a) return(selftest_sigblk())
  arg <- function(k, def) { i <- match(k, a); if (is.na(i)) def else a[i + 1] }
  dir <- arg("--dir", file.path(PCA24, "sigblk_run")); outdir <- arg("--out", file.path(PCA24, "out", "sigblk"))
  models <- strsplit(arg("--models", paste(names(MODEL_ROW), collapse = ",")), ",")[[1]]
  dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
  sink(file.path(outdir, "check.txt"), split = TRUE)
  cat("pca24_sigblk_check.R  ", format(Sys.time()), "  host", Sys.info()[["nodename"]], "\nresults:", sub(paste0(normalizePath(REPO), "/"), "", normalizePath(dir), fixed = TRUE), "\n\n")
  selftest_sigblk()
  mf <- file.path(dir, "MD5SUMS_results.txt")
  if (file.exists(mf)) {
    m <- read.table(mf, stringsAsFactors = FALSE, col.names = c("md5", "file"))
    got <- unname(tools::md5sum(file.path(dir, m$file)))
    cat(sprintf("\nMD5SUMS_results.txt: %d files, %d match\n", nrow(m), sum(got == m$md5, na.rm = TRUE)))
    if (any(is.na(got) | got != m$md5)) stop("result files differ from MD5SUMS_results.txt")
  }
  src <- read_sources(); meta <- build_meta(); cmp <- list(); BL <- list(); complete <- TRUE
  for (model in models) {
    row <- MODEL_ROW[[model]]; files <- sort(Sys.glob(file.path(dir, "results", sprintf("sigfb_%s__*-*.json", model))), method = "radix")
    cat(sprintf("\n== %s: %d files\n", model, length(files)))
    if (!length(files)) { cat("  no files\n"); complete <- FALSE; next }
    R <- read_sigblk(files, meta); cat(R$log, sep = "\n"); s <- R$stats; M <- R$all_meta
    cat(sprintf("  1. texts %d (expected %d), twice %d, text differs from the corpus file %d, wrong setting %d\n",
                nrow(M), N_EXPECT, sum(duplicated(M$key)), s[["text_differs"]], s[["bad_setting"]]))
    print(table(corpus = factor(M$corpus, c("graphcorpus", "graphcorpus_gpt", SAGAWA)), category = M$category))
    if (anyDuplicated(M$key) || s[["text_differs"]] > 0 || s[["bad_setting"]] > 0) stop("check 1 failed for ", model)
    if (nrow(M) != N_EXPECT) { complete <- FALSE; cat("  NOT COMPLETE\n") }
    cat(sprintf("  2. max |sum of token values - ll| %.2e;  max |(ll_l2r - ll_r2l)/T - sigma_fb| %.2e\n", s[["dsum"]], s[["dsig"]]))
    if (s[["dsum"]] >= 1e-3 || s[["dsig"]] >= 1e-9) stop("check 2 failed for ", model)
    cat(sprintf("  3. arrangements not split into 4 blocks: %d texts;  4 blocks but a sentence's token count depends on the order: %d texts;\n     in blocks.tsv.gz: %d texts.  Left out of the A-at-ends comparison as in the stored run (n_blocks != 4 or degenerate): %d\n",
                s[["not_four"]], s[["seam"]], sum(M$blocks_ok), s[["excluded_like_stored"]]))
    if (any(!M$blocks_ok)) { cat("     texts left out of blocks.tsv.gz:\n"); print(M[!M$blocks_ok, c("key", "T", "n_blocks")], row.names = FALSE) }
    sf <- source_files(src[src$name == row, ]); cat(sprintf("  4. stored run (%s): %d files\n", row, length(sf)))
    Old <- extract_dirs(sf, meta); cat(Old$log[grepl("check:", Old$log)], sep = "\n")
    C <- compare_runs(R$D, Old, model); cmp[[model]] <- cbind(C$row, not_four = s[["not_four"]], seam = s[["seam"]], in_blocks = sum(M$blocks_ok))
    with(C$row, cat(sprintf("     matched %d of %d / %d;  T differs %d\n     per token: |l2r new - stored| max %.2e median %.2e q99 %.2e\n                |r2l new - stored| max %.2e median %.2e q99 %.2e\n                |sigma new - stored| max %.2e median %.2e q99 %.2e\n     verdict %s\n",
                                n_matched, n_new, n_stored, T_differs, l2r_max, l2r_median, l2r_q99, r2l_max, r2l_median, r2l_q99,
                                sigma_max, sigma_median, sigma_q99, verdict)))
    cat("  5. sentence A at either end rather than in the middle, causal - non-causal, all corpora:\n")
    print(C$side, row.names = FALSE, digits = 3)
    cat(sprintf("     correlation of the per-text r2l effect, new vs stored: %.4f\n     by corpus set (r2l):\n", C$row$endsA_r2l_cor))
    bs <- function(tb) tb[tb$sentence == "A" & tb$effect == "ends" & tb$quantity == "r2l" & tb$group %in% SETS, c("group", "diff", "t")]
    x <- merge(bs(C$sets_new), bs(C$sets_old), by = "group", suffixes = c("_new", "_stored")); print(x, row.names = FALSE, digits = 3)
    if (!is.null(R$blocks)) BL[[model]] <- cbind(model = model, R$blocks, stringsAsFactors = FALSE)
    rm(R); invisible(gc())
  }
  if (length(cmp)) write_tsv(do.call(rbind, cmp), file.path(outdir, "compare.tsv"))
  if (length(BL)) {
    gz <- gzfile(file.path(outdir, "blocks.tsv.gz"), "w"); write.table(do.call(rbind, BL), gz, sep = "\t", quote = FALSE, row.names = FALSE); close(gz)
  }
  cat("\n", if (complete) "ALL MODELS COMPLETE" else "NOT COMPLETE", "\n")
  if (length(cmp)) cat(if (all(vapply(cmp, function(x) x$verdict == "ok", TRUE))) "ALL ROWS ok" else "some row(s) to CHECK (see check 4)", "\n")
  cat("written:", paste(list.files(outdir), collapse = ", "), "\n")
  sink()
  if (!complete) quit(status = 1)
}

if (sys.nframe() == 0) main_sigblk_check()
