#!/usr/bin/env Rscript
# =============================================================================
# stamp.R -- after re-reading a paragraph, write the current fingerprints (% claim:)
# and checksums (% src:) into its tags, and record the change in paper/revisions.md.
# Stamp only what you have re-read: the stamp says "this paragraph is still right for
# these values / this code".
#
#   Rscript paper/stamp.R sec_results.tex:42 [--note "still true"]
#           the paragraph that contains line 42 of paper/sec_results.tex
#   Rscript paper/stamp.R --claim C16 [--note "..."]
#           every paragraph tagged with C16
#   Rscript paper/stamp.R --new
#           only tags without a fingerprint or checksum yet (a paragraph just written;
#           a first stamp is not recorded in revisions.md)
#
# The numbers must be up to date first (paper/make_numbers.R --check).
#        Rscript paper/stamp.R --selftest
# =============================================================================

get_dir <- function() { a <- commandArgs(trailingOnly = FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)]); if (length(f)) dirname(normalizePath(f)) else getwd() }
PAPER_DIR <- get_dir()
source(file.path(PAPER_DIR, "check_paper.R"))     # load_ctx, tex_files, paper_lib.R, make_numbers.R (main guarded)

# re-stamp the tag lines of the paragraphs that `pick` selects; returns the new lines and the changes
restamp_lines <- function(lines, file, ctx, pick, only_missing = FALSE) {
  ch <- data.frame(file = character(), line = integer(), first = integer(), last = integer(), what = character(), old = character(), new = character())
  for (p in tex_paragraphs(lines, file)) {
    if (!pick(p)) next
    for (j in grep("^\\s*%\\s*claim:", lines[p$lines])) {
      ln <- p$lines[j]; pre <- sub("^(\\s*%\\s*claim:\\s*).*$", "\\1", lines[ln])
      t <- parse_claim_tag(sub("^\\s*%\\s*claim:\\s*", "", lines[ln])); items <- character()
      for (i in seq_len(nrow(t))) {
        id <- t$claim[i]; cur <- if (!is.na(id) && id %in% names(ctx$fp)) unname(ctx$fp[id]) else NA
        if (is.na(id) || id == "-" || !id %in% ctx$ids) { items <- c(items, t$raw[i]); next }
        new <- if (only_missing && !is.na(t$fp[i])) t$fp[i] else cur
        if (!identical(new, t$fp[i]) && !(is.na(new) && is.na(t$fp[i])))
          ch[nrow(ch) + 1, ] <- list(file, ln, p$start, p$end, id, ifelse(is.na(t$fp[i]), "", t$fp[i]), ifelse(is.na(new), "", new))
        items <- c(items, if (is.na(new)) id else paste0(id, " @", new))
      }
      lines[ln] <- paste0(pre, paste(items, collapse = ", "))
    }
    for (j in grep("^\\s*%\\s*src:", lines[p$lines])) {
      ln <- p$lines[j]; pre <- sub("^(\\s*%\\s*src:\\s*).*$", "\\1", lines[ln])
      s <- parse_src_tag(sub("^\\s*%\\s*src:\\s*", "", lines[ln]))
      if (is.na(s$file) || s$file == "-" || is.na(s$fun)) next
      cur <- fun_md5(file.path(ctx$root, s$file), s$fun); if (is.na(cur)) next
      new <- if (only_missing && !is.na(s$md5)) s$md5 else cur
      if (!identical(new, s$md5)) ch[nrow(ch) + 1, ] <- list(file, ln, p$start, p$end, paste("src", s$file, s$fun), ifelse(is.na(s$md5), "", s$md5), new)
      lines[ln] <- paste0(pre, s$file, " ", s$fun, " @", new)
    }
  }
  list(lines = lines, changes = ch)
}

record_lines <- function(ch, note, date = format(Sys.Date())) {
  ch <- ch[nzchar(ch$old), , drop = FALSE]; if (!nrow(ch)) return(character())
  unname(vapply(split(ch, paste(ch$file, ch$first)), function(d) sprintf("- %s %s:%d–%d：%s%s", date, d$file[1], d$first[1], d$last[1],
    paste(sprintf("%s @%s → @%s", d$what, d$old, d$new), collapse = "、"), if (nzchar(note)) paste0("（", note, "）") else ""), ""))
}

append_record <- function(f, rec) {
  if (!length(rec)) return(invisible())
  l <- readLines(f, warn = FALSE, encoding = "UTF-8"); h <- "## 段落の印の付け替え"
  if (!h %in% l) l <- c(l, "", h, "", "読み直して文がまだ正しいことを確かめたあと、paper/stamp.R で付け替えた印（日付、段落、主張や出典、前 → 後、メモ）。", "")
  writeLines(enc2utf8(c(l, rec)), f, useBytes = TRUE)
}

selftest_stamp <- function() {
  root <- tempfile("st"); dir.create(file.path(root, "R"), recursive = TRUE)
  writeLines(c("f <- function(x) x + 1"), file.path(root, "R", "a.R")); mf <- fun_md5(file.path(root, "R", "a.R"), "f")
  ctx <- list(ids = c("C1", "C6", "C7", "M5"), fp = c(C6 = "aaaa1111", C7 = "bbbb2222"), root = root)
  L <- c("% claim: C6 @00000000, C7", "Text \\V{x}.", "", "  % claim: C1", "More.", "", "% claim: M5", "% src: R/a.R f @11111111", "Methods.", "", "% claim: C6", "New.")
  r <- restamp_lines(L, "t.tex", ctx, function(p) p$start == 1)
  ok <- c(restamp_one = identical(r$lines[1], "% claim: C6 @aaaa1111, C7 @bbbb2222") && identical(r$lines[11], "% claim: C6"),
          changes = nrow(r$changes) == 2 && identical(r$changes$old, c("00000000", "")))
  r2 <- restamp_lines(L, "t.tex", ctx, function(p) TRUE, only_missing = TRUE)
  ok["new_only"] <- identical(r2$lines[1], "% claim: C6 @00000000, C7 @bbbb2222") && identical(r2$lines[11], "% claim: C6 @aaaa1111") && identical(r2$lines[8], "% src: R/a.R f @11111111")
  r3 <- restamp_lines(L, "t.tex", ctx, function(p) p$start == 7)
  ok["src"] <- identical(r3$lines[8], sprintf("%% src: R/a.R f @%s", mf)) && identical(r3$lines[7], "% claim: M5")
  ok["numberless_claim_unchanged"] <- identical(restamp_lines(L, "t.tex", ctx, function(p) p$start == 4)$lines[4], "  % claim: C1")
  rec <- record_lines(r$changes, "still true", date = "2026-12-07")
  ok["record_only_restamps"] <- length(rec) == 1 && identical(rec, "- 2026-12-07 t.tex:1–2：C6 @00000000 → @aaaa1111（still true）")
  f <- file.path(root, "rev.md"); writeLines(c("# 修正表", "", "## R1"), f); append_record(f, rec); append_record(f, rec)
  l <- readLines(f, encoding = "UTF-8"); ok["record_appended"] <- sum(l == "## 段落の印の付け替え") == 1 && sum(l == rec) == 2
  unlink(root, recursive = TRUE)
  print(ok); if (!all(ok)) quit(status = 1); cat("selftest OK\n")
}

main_stamp <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  if ("--selftest" %in% a) return(selftest_stamp())
  R <- fresh_root(dirname(PAPER_DIR)); paper <- file.path(R$pca24, "paper")
  i <- match("--note", a); note <- if (is.na(i)) "" else a[i + 1]; if (!is.na(i)) a <- a[-c(i, i + 1)]
  o <- capture.output(rc <- run_make(R, check = TRUE)); if (rc != 0) { cat(o, sep = "\n"); stop("the numbers are not up to date: run Rscript paper/make_numbers.R first") }
  ctx <- load_ctx(R); only_missing <- "--new" %in% a; picks <- list()
  if (only_missing) for (f in tex_files(paper)) picks[[f]] <- function(p) TRUE
  else if ("--claim" %in% a) { id <- a[match("--claim", a) + 1]; for (f in tex_files(paper)) picks[[f]] <- local({ id <- id; function(p) !is.null(p$claims) && id %in% p$claims$claim }) }
  else { m <- regmatches(a[1], regexec("^(.+):([0-9]+)$", a[1]))[[1]]; if (!length(m)) stop("usage: Rscript paper/stamp.R FILE:LINE | --claim ID | --new  [--note TEXT]")
    f <- file.path(paper, basename(m[2])); if (!file.exists(f)) stop("no file ", f); ln <- as.integer(m[3])
    picks[[f]] <- function(p) p$start <= ln && ln <= p$end }
  all_ch <- NULL
  for (f in names(picks)) {
    lines <- readLines(f, warn = FALSE, encoding = "UTF-8")
    r <- restamp_lines(lines, basename(f), ctx, picks[[f]], only_missing)
    if (!identical(r$lines, lines)) writeLines(enc2utf8(r$lines), f, useBytes = TRUE)
    all_ch <- rbind(all_ch, r$changes)
  }
  if (is.null(all_ch) || !nrow(all_ch)) { cat("nothing to stamp\n"); return(invisible()) }
  for (k in seq_len(nrow(all_ch))) cat(sprintf("%s:%d  %s  %s -> %s\n", all_ch$file[k], all_ch$line[k], all_ch$what[k], if (nzchar(all_ch$old[k])) paste0("@", all_ch$old[k]) else "(none)", paste0("@", all_ch$new[k])))
  rec <- record_lines(all_ch, note); append_record(file.path(paper, "revisions.md"), rec)
  if (length(rec)) cat(sprintf("recorded %d re-stamp(s) in paper/revisions.md\n", length(rec)))
}

if (sys.nframe() == 0) main_stamp()
