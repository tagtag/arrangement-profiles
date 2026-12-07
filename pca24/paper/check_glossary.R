#!/usr/bin/env Rscript
# =============================================================================
# check_glossary.R -- checks the glossary table itself (paper/glossary.md)
#
# The glossary fixes one Japanese and one English wording per concept.  This
# script checks that the table can do that job:
#   1. every row has a term (言葉) and an English wording (英語)
#   2. no Japanese term and no English wording is given to two rows
#   3. no symbol is given to two rows
#   4. no banned wording (使わない言い方) is the fixed wording of some row
#      (Japanese or English), and no banned English wording occurs as a whole
#      word inside a fixed English wording
# Format: the English wordings of one row are separated by ";", the banned
# cell is "日本語、日本語；English, English".
# A banned wording followed by a note in full-width parentheses, e.g.
# "order（並べ方の意味で）", depends on its context: it is listed for the reader
# and is not checked here or in the text checks.
#
# usage: Rscript paper/check_glossary.R [paper/glossary.md]
#        Rscript paper/check_glossary.R --selftest
# Exit status 1 if any check fails.
# =============================================================================

# the table is UTF-8 Japanese: the regular expressions need a UTF-8 locale (Rscript may start in the C locale)
for (loc in c("C.UTF-8", "C.utf8", "en_US.UTF-8", "ja_JP.UTF-8"))
  if (nzchar(suppressWarnings(Sys.setlocale("LC_CTYPE", loc)))) break
if (!isTRUE(l10n_info()$`UTF-8`)) stop("check_glossary.R needs a UTF-8 locale")

COLS <- c("term", "symbol", "english", "meaning", "origin", "banned")

read_glossary <- function(lines) {
  rows <- list(); sec <- NA_character_
  for (i in seq_along(lines)) {
    l <- lines[i]
    if (grepl("^#{2,3} ", l)) sec <- sub("^#+ ", "", l)
    if (!grepl("^\\| ", l) || grepl("^\\| ---", l) || grepl("^\\| 言葉 \\|", l)) next
    cells <- trimws(strsplit(sub("\\|\\s*$", "", sub("^\\|", "", l)), "|", fixed = TRUE)[[1]])
    if (length(cells) != length(COLS)) stop(sprintf("line %d: %d cells, expected %d", i, length(cells), length(COLS)))
    rows[[length(rows) + 1]] <- data.frame(line = i, section = sec, t(setNames(cells, COLS)), stringsAsFactors = FALSE)
  }
  do.call(rbind, rows)
}

strip_note <- function(x) trimws(gsub("（[^）]*）", "", x))
split_items <- function(x, sep) { x <- strip_note(x); v <- trimws(strsplit(x, sep)[[1]]); v[nzchar(v) & v != "—"] }
has_note <- function(x) grepl("（[^）]*）\\s*$", trimws(x))

# the banned cell: "日本語, 日本語；English, English" (either side may be empty)
banned_items <- function(cell) {
  parts <- strsplit(cell, "；", fixed = TRUE)[[1]]
  ja <- if (length(parts) >= 1) parts[1] else ""; en <- if (length(parts) >= 2) parts[2] else ""
  if (length(parts) == 1 && !grepl("[^ -~]", ja)) { en <- ja; ja <- "" }   # an English-only cell
  pick <- function(s, sep) { v <- trimws(strsplit(s, sep)[[1]]); v <- v[nzchar(v)]; v[!has_note(v)] }
  list(ja = pick(ja, "、"), en = pick(en, ","))
}

# a whole word: not preceded or followed by a letter, digit or underscore (x is not inside x_π)
whole_word <- function(phrase, text, ignore.case = TRUE)
  grepl(paste0("(^|[^A-Za-z0-9_])", gsub("([.|()\\^{}+$*?\\[\\]\\\\])", "\\\\\\1", phrase), "($|[^A-Za-z0-9_])"), text, ignore.case = ignore.case)

check_glossary <- function(g) {
  fail <- character()
  add <- function(...) fail <<- c(fail, sprintf(...))
  for (k in seq_len(nrow(g))) {
    if (!nzchar(g$term[k])) add("line %d: no term", g$line[k])
    if (!nzchar(strip_note(g$english[k]))) add("line %d (%s): no English wording", g$line[k], g$term[k])
  }
  # a term keeps its parentheses (文（文字列として） and 文（トークン列として） are two terms);
  # English wordings of one row are separated by ";" (a wording may contain commas)
  ja <- lapply(g$term, function(x) { v <- trimws(strsplit(x, "、")[[1]]); v[nzchar(v)] })
  en <- lapply(g$english, split_items, sep = ";")
  sym <- lapply(g$symbol, split_items, sep = "、")
  dup <- function(lst, what) {
    v <- unlist(lst); owner <- rep(seq_along(lst), lengths(lst))
    for (x in unique(v[duplicated(v)])) {
      ks <- unique(owner[v == x]); if (length(ks) > 1) add("%s '%s' on lines %s", what, x, paste(g$line[ks], collapse = ", "))
    }
  }
  dup(ja, "Japanese term"); dup(en, "English wording"); dup(sym, "symbol")
  fixed_ja <- unlist(ja); fixed_en <- unlist(en)
  for (k in seq_len(nrow(g))) {
    b <- banned_items(g$banned[k])
    for (x in b$ja) {
      if (x %in% fixed_ja) { add("line %d: banned '%s' is a fixed Japanese term", g$line[k], x); next }
      # Japanese has no word boundaries: a banned item inside a fixed term (ブロック in
      # ブロック単位のエントロピー生成) would flag every use of the fixed term
      for (f in fixed_ja) if (if (grepl("[^ -~]", x)) grepl(x, f, fixed = TRUE) else whole_word(x, f, ignore.case = FALSE))
        add("line %d: banned '%s' occurs in the fixed term '%s'", g$line[k], x, f)
    }
    for (x in b$en) {
      if (tolower(x) %in% tolower(fixed_en)) add("line %d: banned '%s' is a fixed English wording", g$line[k], x)
      else for (f in fixed_en) if (whole_word(x, f)) add("line %d: banned '%s' occurs in the fixed wording '%s'", g$line[k], x, f)
    }
  }
  fail
}

selftest <- function() {
  ok_table <- c("## 1", "| 言葉 | 記号 | 英語 | 意味 | 出どころ | 使わない言い方 |", "| --- | --- | --- | --- | --- | --- |",
                "| 並べ方 | π | arrangement | x | y | 順列；permutation, order（並べ方の意味で） |",
                "| 隣り合う | | adjacent | x | y | 隣接する；neighbouring |")
  g <- read_glossary(ok_table)
  r <- c(clean = length(check_glossary(g)) == 0,
         context_skipped = !("order" %in% banned_items(g$banned[1])$en))
  bad <- c(ok_table, "| 並べ方 | | permutation | x | y | |", "| 文の組 | | sentence pair | x | y | adjacent |", "| 空 | | | x | y | |",
           "| 対比 | | the linear, quadratic and cubic contrasts; the rest | x | y | pair |",
           "| ブロック単位のエントロピー生成 | | block-level entropy production | x | y | |", "| 文（トークン列として） | | sentence token sequence | x | y | ブロック |")
  f <- check_glossary(read_glossary(bad))
  r <- c(r, dup_ja = any(grepl("Japanese term '並べ方'", f)), banned_fixed = any(grepl("banned 'permutation' is a fixed", f)),
         banned_en_only = any(grepl("banned 'adjacent' is a fixed", f)), no_english = any(grepl("no English", f)),
         comma_in_wording = !any(grepl("'the linear'", f)), banned_inside = any(grepl("banned 'pair' occurs in the fixed wording 'sentence pair'", f)),
         banned_inside_ja = any(grepl("banned 'ブロック' occurs in the fixed term", f)))
  print(r); if (!all(r)) quit(status = 1); cat("selftest OK\n")
}

main <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  if ("--selftest" %in% a) return(selftest())
  f <- if (length(a)) a[1] else "paper/glossary.md"
  g <- read_glossary(readLines(f, encoding = "UTF-8", warn = FALSE))
  cat(sprintf("%s: %d rows\n", f, nrow(g)))
  fail <- check_glossary(g)
  if (length(fail)) { cat("FAIL\n", paste0("  ", fail, "\n"), sep = ""); quit(status = 1) }
  cat("glossary OK\n")
}

if (sys.nframe() == 0) main()
