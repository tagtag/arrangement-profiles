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
    cl <- grep("^\\s*%\\s*claim:", L); sr <- grep("^\\s*%\\s*src:", L)
    body <- tex_strip_comment(L); body[grepl(TEX_STRUCT, body)] <- ""
    txt <- paste(body, collapse = "\n")
    bare <- gsub("\\\\(V|ref|eqref|cite|citep|citet|label|url)\\{[^}]*\\}", "", txt)
    prose <- grepl("[A-Za-z]{2,}", gsub("\\\\[A-Za-z]+\\*?", "", bare))
    claims <- if (length(cl)) do.call(rbind, lapply(cl, function(j) cbind(parse_claim_tag(sub("^\\s*%\\s*claim:\\s*", "", L[j])), line = ln[j]))) else NULL
    srcs <- if (length(sr)) do.call(rbind, lapply(sr, function(j) cbind(parse_src_tag(sub("^\\s*%\\s*src:\\s*", "", L[j])), line = ln[j]))) else NULL
    out[[length(out) + 1]] <- list(file = file, start = b$start[i], end = b$end[i], prose = prose, claims = claims, srcs = srcs,
                                    text = body, lines = ln)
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
