# =============================================================================
# paper_lib.R -- reading the LaTeX sources of the paper (paper/sec_*.tex):
# paragraphs, their tags, the number names they quote, bare numbers, and the
# checksums of the source functions that Methods paragraphs describe.
# Used by check_paper.R and stamp.R.
#
# Tags are TeX comment lines inside a paragraph (a block of non-blank lines):
#   % claim: C16 @3f9a1b2c            the paragraph states claim C16 (paper/outline.md);
#   % claim: C9 @9f580d0b, C10 @d4bb51ff   @ = the fingerprint of the claim's printed
#                                     numbers (paper/claims_fp.tsv) when the paragraph was
#                                     last checked against them; a claim without numbers
#                                     takes no fingerprint
#   % claim: -                        a paragraph that states no claim (a transition)
#   % src: R/pca24_meanlogp.R adjacency_per_text @a1b2c3d4
#                                     the code the paragraph describes (Methods): a file
#                                     relative to pca24/ and a function in it ("-" = the
#                                     whole file); @ = the checksum of that function's text
#                                     when the paragraph was last checked against it
#   % src: -                          a Methods paragraph that describes no code
# =============================================================================

TEX_STRUCT <- "^\\s*\\\\(section|subsection|subsubsection|paragraph|label|input|include|begin|end|maketitle|bibliography|bibliographystyle|appendix|clearpage|newpage|centering|caption|includegraphics)\\b"

tex_strip_comment <- function(s) sub("(^|[^\\\\])%.*$", "\\1", s)

# blocks of consecutive non-blank lines: data.frame(start, end)
tex_blocks <- function(lines) {
  nb <- nzchar(trimws(lines)); if (!any(nb)) return(data.frame(start = integer(), end = integer()))
  r <- rle(nb); ends <- cumsum(r$lengths); starts <- ends - r$lengths + 1
  data.frame(start = starts[r$values], end = ends[r$values])
}

parse_claim_tag <- function(x) {
  items <- trimws(strsplit(x, ",", fixed = TRUE)[[1]]); items <- items[nzchar(items)]
  do.call(rbind, lapply(items, function(it) {
    m <- regmatches(it, regexec("^([A-Z][0-9]+[a-z]?|-)\\s*(@([0-9a-f]{8}))?$", it))[[1]]
    if (!length(m)) data.frame(claim = NA_character_, fp = NA_character_, raw = it)
    else data.frame(claim = m[2], fp = if (nzchar(m[4])) m[4] else NA_character_, raw = it)
  }))
}

parse_src_tag <- function(x) {
  m <- regmatches(x, regexec("^(\\S+)(\\s+(\\S+))?(\\s+@([0-9a-f]{8}))?\\s*$", trimws(x)))[[1]]
  if (!length(m)) return(data.frame(file = NA_character_, fun = NA_character_, md5 = NA_character_, raw = x))
  data.frame(file = m[2], fun = if (nzchar(m[4])) m[4] else NA_character_, md5 = if (nzchar(m[6])) m[6] else NA_character_, raw = x)
}

# the paragraphs of one file, with their tags and their text without comments and structure lines
tex_paragraphs <- function(lines, file = "x.tex") {
  b <- tex_blocks(lines); out <- list()
  for (i in seq_len(nrow(b))) {
    ln <- b$start[i]:b$end[i]; L <- lines[ln]
    cl <- grep("^\\s*%\\s*claim:", L); sr <- grep("^\\s*%\\s*src:", L); pa <- grep("^\\s*%\\s*para:", L)
    body <- tex_strip_comment(L); body[grepl(TEX_STRUCT, body)] <- ""
    txt <- paste(body, collapse = "\n")
    bare <- gsub("\\\\(V|ref|eqref|cite|citep|citet|label|url)\\{[^}]*\\}", "", txt)
    prose <- grepl("[A-Za-z]{2,}", gsub("\\\\[A-Za-z]+\\*?", "", bare))
    claims <- if (length(cl)) do.call(rbind, lapply(cl, function(j) cbind(parse_claim_tag(sub("^\\s*%\\s*claim:\\s*", "", L[j])), line = ln[j]))) else NULL
    srcs <- if (length(sr)) do.call(rbind, lapply(sr, function(j) cbind(parse_src_tag(sub("^\\s*%\\s*src:\\s*", "", L[j])), line = ln[j]))) else NULL
    para <- if (length(pa)) trimws(sub("^\\s*%\\s*para:\\s*", "", L[pa])) else character()
    out[[length(out) + 1]] <- list(file = file, start = b$start[i], end = b$end[i], prose = prose, claims = claims, srcs = srcs,
                                    para = para, para_line = ln[pa], text = body, lines = ln)
  }
  out
}

# ------------------------------------------------------------- bare numbers --
# numbers typed into the text.  Removed first: comments, \V{...}, the arguments of \ref, \cite,
# \label, \input, \includegraphics, \url, environment names, integers inside math, and the
# patterns of paper/allowed_numbers.tsv (regex <TAB> reason).
read_allowed <- function(f) {
  if (!file.exists(f)) return(data.frame(pattern = character(), reason = character()))
  l <- readLines(f, warn = FALSE, encoding = "UTF-8"); l <- l[!grepl("^#", l) & nzchar(trimws(l))]
  read.delim(textConnection(l), colClasses = "character", quote = "", na.strings = character())
}

strip_math_integers <- function(s) {
  fix <- function(seg) gsub("(?<![0-9.])[0-9]+(?![0-9]*\\.[0-9])", "", seg, perl = TRUE)
  for (pat in c("\\$[^$]*\\$", "\\\\\\(.*?\\\\\\)", "\\\\\\[.*?\\\\\\]")) {
    m <- gregexpr(pat, s, perl = TRUE); regmatches(s, m) <- lapply(regmatches(s, m), function(z) vapply(z, fix, ""))
  }
  s
}

bare_numbers <- function(lines, allowed) {
  out <- character(); in_math <- FALSE
  for (i in seq_along(lines)) {
    s <- tex_strip_comment(lines[i])
    if (grepl("\\\\begin\\{(equation|align|gather|multline|eqnarray)\\*?\\}", s)) in_math <- TRUE
    was_math <- in_math
    if (grepl("\\\\end\\{(equation|align|gather|multline|eqnarray)\\*?\\}", s)) in_math <- FALSE
    s <- gsub("\\\\(V|ref|eqref|cref|Cref|cite|citep|citet|label|input|include|url|href|begin|end|usepackage|documentclass)(\\[[^]]*\\])?\\{[^}]*\\}", "", s)
    s <- gsub("\\\\includegraphics(\\[[^]]*\\])?\\{[^}]*\\}", "", s)
    s <- if (was_math) gsub("(?<![0-9.])[0-9]+(?![0-9]*\\.[0-9])", "", s, perl = TRUE) else strip_math_integers(s)
    for (p in allowed$pattern) s <- gsub(p, "", s, perl = TRUE)
    tok <- regmatches(s, gregexpr("[0-9]+([.,][0-9]+)*", s))[[1]]
    if (length(tok)) out <- c(out, sprintf("%d: %s", i, paste(unique(tok), collapse = " ")))
  }
  out
}

# ----------------------------------------------------- source checksums --
md5_string <- function(x) { f <- tempfile(); on.exit(unlink(f)); writeBin(charToRaw(enc2utf8(paste(x, collapse = "\n"))), f); unname(tools::md5sum(f)) }

# the text of a function (R: a top-level  name <- function ...; Python: a top-level def or class)
fun_text <- function(path, fun) {
  if (!file.exists(path)) return(NULL)
  l <- readLines(path, warn = FALSE, encoding = "UTF-8")
  if (identical(fun, "-")) return(l)
  if (grepl("\\.R$", path)) {
    ex <- tryCatch(parse(path, keep.source = TRUE), error = function(e) NULL); if (is.null(ex)) return(NULL)
    sr <- attr(ex, "srcref")
    for (i in seq_along(ex)) { e <- ex[[i]]
      if (is.call(e) && as.character(e[[1]]) %in% c("<-", "=") && is.name(e[[2]]) && as.character(e[[2]]) == fun &&
          is.call(e[[3]]) && identical(e[[3]][[1]], as.name("function"))) return(as.character(sr[[i]])) }
    return(NULL)
  }
  if (grepl("\\.py$", path)) {
    s <- grep(sprintf("^(def|class) %s\\b", fun), l); if (length(s) != 1) return(NULL)
    nxt <- grep("^(def|class|@|[A-Za-z_])", l); nxt <- nxt[nxt > s]
    e <- if (length(nxt)) nxt[1] - 1 else length(l)
    while (e > s && !nzchar(trimws(l[e]))) e <- e - 1
    return(l[s:e])
  }
  NULL
}
fun_md5 <- function(path, fun) { t <- fun_text(path, fun); if (is.null(t)) NA_character_ else substr(md5_string(t), 1, 8) }

# ---------------------------------------------------------- paragraph plan --
# The table under "## \u6bb5\u843d\u306e\u8a2d\u8a08" (paragraph plan) in paper/outline.md lists the paragraphs in the order
# they are written: | name | claims | topic | words first used |  (each word in `backticks`).  Each paragraph of the
# text carries  % para: name.  A word of the last column may not appear in any paragraph
# before the one that lists it, and must appear in that one.  Words are matched without
# regard to case, with an optional plural s; words written $...$ are symbols, matched in
# the LaTeX source with case.  Headings are not counted.
read_plan <- function(lines) {
  h <- grep("^##\\s*\u6bb5\u843d\u306e\u8a2d\u8a08", lines, perl = TRUE); if (!length(h)) return(NULL)
  nxt <- grep("^##\\s", lines, perl = TRUE); nxt <- nxt[nxt > h[1]]; end <- if (length(nxt)) nxt[1] - 1 else length(lines)
  rows <- lines[seq(h[1] + 1, end)]; rows <- rows[grepl("^\\|", rows)]
  rows <- rows[-1]; rows <- rows[!grepl("^\\|\\s*:?-{3}", rows)]   # the header row and the separator
  cells <- lapply(rows, function(r) trimws(strsplit(sub("^\\|", "", sub("\\|\\s*$", "", r)), "|", fixed = TRUE)[[1]]))
  cells <- Filter(function(x) length(x) >= 4 && grepl("^[a-z][a-z0-9.]*$", x[1]), cells)
  split_list <- function(x, sep) { v <- gsub("^`|`$", "", trimws(strsplit(x, sep, perl = TRUE)[[1]])); v[nzchar(v) & v != "-" & v != "\uff08\u306a\u3057\uff09"] }
  data.frame(id = vapply(cells, `[`, "", 1), stringsAsFactors = FALSE,
             claims = I(lapply(cells, function(x) split_list(x[2], ","))),
             topic = vapply(cells, `[`, "", 3),
             terms = I(lapply(cells, function(x) split_list(x[4], "[\uff1b;]"))))
}

plan_text <- function(body) {
  t <- paste(body, collapse = "\n")
  t <- gsub("\\\\(V|ref|eqref|cite|citep|citet|label|url)\\{[^}]*\\}", " ", t)
  t <- gsub("~", " ", t, fixed = TRUE); t <- gsub("--", "\u2013", t, fixed = TRUE, useBytes = TRUE)   # an en dash is -- in LaTeX
  t <- enc2utf8(t); Encoding(t) <- "UTF-8"
  list(prose = gsub("\\$[^$]*\\$", " ", t), all = t)
}

# the regex of a plan word (not a $...$ symbol): words separated by any white space, any case,
# optional plural ending, not part of a longer word
plan_word_regex <- function(term) {
  u8 <- function(x) { x <- enc2utf8(x); Encoding(x) <- "UTF-8"; x }
  esc <- function(x) u8(gsub("([.\\\\|()\\[\\]{}^$*+?])", "\\\\\\1", x, perl = TRUE, useBytes = TRUE))
  w <- u8(strsplit(u8(term), "\\s+", useBytes = TRUE)[[1]])
  core <- paste(vapply(w, esc, ""), collapse = "\\s+")
  u8(paste0("(?i)(?<![A-Za-z0-9-])", core, "(?:s|es)?(?![A-Za-z0-9])"))
}

# longer: plan words that contain term (such as "principal component analysis" for "principal
# component"); their occurrences are removed first, so that they do not count as uses of term
# (used for the early-use check only: a longer word may introduce a shorter one in the same paragraph)
plan_has <- function(term, pt, longer = character()) {
  u8 <- function(x) { x <- enc2utf8(x); Encoding(x) <- "UTF-8"; x }   # the plan and the text are UTF-8 in any locale
  term <- u8(term); pt <- lapply(pt, u8)
  esc <- function(x) u8(gsub("([.\\\\|()\\[\\]{}^$*+?])", "\\\\\\1", x, perl = TRUE, useBytes = TRUE))
  if (grepl("^\\$.*\\$$", term)) {
    inner <- sub("^\\$(.*)\\$$", "\\1", term)
    pre <- if (startsWith(inner, "\\")) "(?<![A-Za-z])" else "(?<![A-Za-z\\\\])"
    grepl(u8(paste0(pre, esc(inner), "(?![A-Za-z])")), pt$all, perl = TRUE)
  } else {
    prose <- pt$prose
    for (l in longer) prose <- gsub(plan_word_regex(l), " ", prose, perl = TRUE)
    grepl(plan_word_regex(term), prose, perl = TRUE)
  }
}

# paras: the paragraphs of the text, in document order (tex_paragraphs, with $file)
# PREVIEW_FILES: the abstract and the introduction preview words that later paragraphs define, so
# their paragraphs are not checked for words the plan first uses later (decided 2026-12-14); the
# other checks (plan order, claims, their own plan words) still apply to them.
PREVIEW_FILES <- c("sec_abstract.tex", "sec_intro.tex")
check_plan <- function(paras, plan) {
  err <- character(); add <- function(p, ln, msg) err <<- c(err, sprintf("%s:%d: %s", p$file, ln, msg))
  if (is.null(plan)) return(list(errors = "paper/outline.md has no ## \u6bb5\u843d\u306e\u8a2d\u8a08 table", unwritten = character()))
  seen <- character(); last <- 0L; all_terms <- unique(unlist(plan$terms))
  for (p in paras) {
    if (!p$prose && !length(p$para)) next
    if (!length(p$para)) { add(p, p$start, "paragraph without % para: (add it to the paragraph plan in paper/outline.md)"); next }
    if (length(p$para) > 1) { add(p, p$para_line[2], "more than one % para: tag"); next }
    id <- p$para; i <- match(id, plan$id)
    if (is.na(i)) { add(p, p$para_line, sprintf("paragraph %s is not in the paragraph plan (paper/outline.md)", id)); next }
    if (id %in% seen) { add(p, p$para_line, sprintf("paragraph %s appears twice", id)); next }
    if (i < last) add(p, p$para_line, sprintf("paragraph %s comes after %s in the text but before it in the plan", id, plan$id[last]))
    seen <- c(seen, id); last <- max(last, i)
    tagged <- if (is.null(p$claims)) character() else setdiff(p$claims$claim, c("-", NA))
    if (!setequal(tagged, plan$claims[[i]]))
      add(p, p$para_line, sprintf("paragraph %s: its claims (%s) differ from the plan (%s)", id,
                                  if (length(tagged)) paste(tagged, collapse = ",") else "-",
                                  if (length(plan$claims[[i]])) paste(plan$claims[[i]], collapse = ",") else "-"))
    pt <- plan_text(p$text)
    for (j in seq_len(nrow(plan))) for (t in plan$terms[[j]]) {
      lg <- if (grepl("^\\$.*\\$$", t)) character() else
        Filter(function(o) o != t && !grepl("^\\$.*\\$$", o) && grepl(plan_word_regex(t), o, perl = TRUE), all_terms)
      if (j > i && !(p$file %in% PREVIEW_FILES) && plan_has(t, pt, lg))
        add(p, p$start, sprintf("paragraph %s uses '%s', which the plan first uses in the later paragraph %s", id, t, plan$id[j]))
      if (j == i && !plan_has(t, pt))
        add(p, p$start, sprintf("paragraph %s should first use '%s' (plan), but it does not appear", id, t))
    }
  }
  list(errors = err, unwritten = setdiff(plan$id, seen))
}
