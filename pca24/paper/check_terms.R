#!/usr/bin/env Rscript
# =============================================================================
# check_terms.R -- banned wordings (使わない言い方 of paper/glossary.md) in the
# outline and in the paper sources
#
#   .md files (Japanese: outline.md and other notes): the Japanese banned items
#   .tex files (English): the English banned items, outside LaTeX comments
#
# A banned item with a note in full-width parentheses depends on its context
# and is not checked (see check_glossary.R).  Before searching, every fixed
# wording of the glossary is masked out, so a banned item that is part of a
# fixed wording (先頭 in 先頭空白を付ける, level in block-level) is not reported
# there.  Japanese items are matched as substrings, Latin items as whole words
# (case-sensitive in Japanese text, case-insensitive in English text).
#
# usage: Rscript paper/check_terms.R [--glossary paper/glossary.md] FILE ...
#        Rscript paper/check_terms.R --selftest
# Exit status 1 if a banned wording is found.
# =============================================================================

get_dir <- function() { a <- commandArgs(trailingOnly = FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)]); if (length(f)) dirname(normalizePath(f)) else getwd() }
source(file.path(get_dir(), "check_glossary.R"))     # read_glossary, banned_items, whole_word, split_items (main guarded)

glossary_lists <- function(g) {
  fixed_ja <- unlist(lapply(g$term, function(x) { v <- trimws(strsplit(x, "、")[[1]]); v[nzchar(v)] }))
  fixed_en <- unlist(lapply(g$english, split_items, sep = ";"))
  ban <- do.call(rbind, lapply(seq_len(nrow(g)), function(k) { b <- banned_items(g$banned[k]); use <- split_items(g$english[k], ";")
    rbind(if (length(b$ja)) data.frame(lang = "ja", item = b$ja, use = g$term[k], stringsAsFactors = FALSE),
          if (length(b$en)) data.frame(lang = "en", item = b$en, use = if (length(use)) use[1] else "", stringsAsFactors = FALSE)) }))
  list(fixed_ja = fixed_ja[order(-nchar(fixed_ja))], fixed_en = fixed_en[order(-nchar(fixed_en))], ban = ban)
}

# mask the fixed wordings: Japanese ones as substrings, Latin ones only as whole words
# (the symbol L must not mask the L in MLM)
esc <- function(x) gsub("([.|()\\^{}+$*?\\[\\]\\\\])", "\\\\\\1", x)
mask <- function(s, fixed) {
  for (f in fixed) s <- if (grepl("[^ -~]", f)) gsub(f, strrep("#", nchar(f)), s, fixed = TRUE)
                        else gsub(paste0("(?<![A-Za-z0-9_])", esc(f), "(?![A-Za-z0-9_])"), strrep("#", nchar(f)), s, perl = TRUE)
  s
}
# names in code spans (`out/meanlogp/holdout.tsv`) are not prose
strip_code_spans <- function(s) gsub("`[^`]*`", "``", s)
strip_tex_comment <- function(s) sub("(^|[^\\\\])%.*$", "\\1", s)
# number names (\V{cbd.auc.llada.l2r}, paper/numbers_spec.tsv) are identifiers, not prose
strip_number_names <- function(s) gsub("\\\\V\\{[^}]*\\}", "\\\\V{}", s)

# lang: the LaTeX files are English and the Markdown files Japanese, except the English READMEs (lang = "en").
# In Markdown, code spans and the lines of fenced code blocks are not prose.
check_file <- function(f, gl, lines = readLines(f, encoding = "UTF-8", warn = FALSE), lang = if (grepl("\\.tex$", f)) "en" else "ja") {
  ban <- gl$ban[gl$ban$lang == lang, ]
  tex <- grepl("\\.tex$", f); fl <- grepl("^\\s*```", lines); code <- !tex & lang == "en" & (fl | cumsum(fl) %% 2 == 1)
  out <- character()
  for (i in seq_along(lines)) {
    if (code[i]) next
    s <- lines[i]; s <- strip_number_names(if (tex) strip_tex_comment(s) else strip_code_spans(s))
    s <- mask(s, if (lang == "en") gl$fixed_en else gl$fixed_ja)
    for (k in seq_len(nrow(ban))) {
      x <- ban$item[k]
      hit <- if (grepl("[^ -~]", x)) grepl(x, s, fixed = TRUE) else whole_word(x, s, ignore.case = lang == "en")
      if (hit) out <- c(out, sprintf("%s:%d: '%s' (use: %s)", basename(f), i, x, ban$use[k]))
    }
  }
  out
}

selftest_terms <- function() {
  g <- read_glossary(c("## 1", "| 言葉 | 記号 | 英語 | 意味 | 出どころ | 使わない言い方 |", "| --- | --- | --- | --- | --- | --- |",
    "| ブロック単位のエントロピー生成 | | block-level entropy production | x | y | |",
    "| 24通りの平均 | | the mean over the 24 arrangements | x | y | 水準；level（24通りの平均の意味で）, baseline |",
    "| 先頭空白を付ける | | with a leading space | x | y | |",
    "| 1番目 | | the first place | x | y | 先頭、位置（文について）；slot |",
    "| L | L | L | x | y | |", "| 平均 | m | the mean | x | y | M；average |"))
  gl <- glossary_lists(g)
  a <- check_file("x.md", gl, c("A を先頭に置く。", "先頭空白を付ける計算。", "水準が高い。", "位置の効果", "MLM の値", "M の値", "`out/先頭.tsv`", "AUC \\V{auc.level.l2r}"))
  b <- check_file("x.tex", gl, c("the block-level entropy production", "the baseline is", "% the baseline in a comment", "a slot", "50\\% baseline", "AUC \\V{x.baseline} and a slot"))
  d <- check_file("README.md", gl, c("the baseline of a row", "`baseline.tsv` holds it", "```", "Rscript baseline.R   # a slot", "```", "a slot again", "50% baseline"), lang = "en")
  r <- c(ja_hit = any(grepl("x.md:1: '先頭'", a)), ja_masked = !any(grepl("x.md:2:", a)), ja_plain = any(grepl("x.md:3: '水準'", a)),
         ja_context_skipped = !any(grepl("x.md:4:", a)), latin_mask_whole_word = !any(grepl("x.md:5:", a)),
         latin_hit = any(grepl("x.md:6: 'M'", a)), code_span = !any(grepl("x.md:7:", a)), en_masked = !any(grepl("x.tex:1:", b)), en_hit = any(grepl("x.tex:2: 'baseline'", b)),
         en_comment = !any(grepl("x.tex:3:", b)), en_slot = any(grepl("x.tex:4: 'slot'", b)), escaped_percent = any(grepl("x.tex:5: 'baseline'", b)),
         number_name_ja = !any(grepl("x.md:8:", a)), number_name_en = !any(grepl("x.tex:6: 'baseline'", b)) && any(grepl("x.tex:6: 'slot'", b)),
         readme_hit = any(grepl("README.md:1: 'baseline'", d)), readme_code_span = !any(grepl("README.md:2:", d)),
         readme_fence = !any(grepl("README.md:[345]:", d)), readme_after_fence = any(grepl("README.md:6: 'slot'", d)),
         readme_percent_is_prose = any(grepl("README.md:7: 'baseline'", d)))
  print(r); if (!all(r)) quit(status = 1); cat("selftest OK\n")
}

main_terms <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  if ("--selftest" %in% a) return(selftest_terms())
  i <- match("--glossary", a); gf <- if (is.na(i)) file.path(get_dir(), "glossary.md") else a[i + 1]
  files <- if (is.na(i)) a else a[-c(i, i + 1)]
  if (!length(files)) stop("no files to check")
  gl <- glossary_lists(read_glossary(readLines(gf, encoding = "UTF-8", warn = FALSE)))
  out <- unlist(lapply(files, check_file, gl = gl))
  cat(sprintf("%d file(s), %d banned item(s) in the glossary\n", length(files), nrow(gl$ban)))
  if (length(out)) { cat("FAIL\n", paste0("  ", out, "\n"), sep = ""); quit(status = 1) }
  cat("terms OK\n")
}

if (sys.nframe() == 0) main_terms()
