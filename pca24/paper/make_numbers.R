#!/usr/bin/env Rscript
# =============================================================================
# make_numbers.R -- the numbers of the paper, taken from the output tables
#
# paper/numbers_spec.tsv has one row per number (lines starting with # are comments):
#   key        the name used in the text: \V{key} in the LaTeX files and in paper/outline.md.
#              Letters, digits and . _ : - only.
#   table      an output table, relative to pca24/ (out/<step>/<name>.tsv), or a log of a step
#              (out/<step>/<name>.txt), read as a table with one row per line in the column
#              "line"; its agg must turn the selected lines into the number, e.g.
#              log_num(x, "folds"): the number after the word "folds" or "folds:" (the settings
#              a script ran with, such as the number of folds, written to its log)
#   rows       an R expression on the table's columns that selects rows (empty: every row)
#   column     the column the number is read from
#   agg        empty: exactly one row must be selected, and the number is its value.
#              Otherwise an R expression of x (the selected values of the column), sel
#              (the selected rows) and tab (the whole table), e.g. min(x), max(abs(x)),
#              sum(x < 0), length(x), or a comparison with other rows of the same table.
#   format     a sprintf format (%.3f, %+.3f, %.1f, %d) or sciN (N significant digits,
#              written as 1.7e-6 / 1.7\times10^{-6}), or pval (a p-value: %.3f from 0.001
#              up, sci1 below 0.001, so that 0.013 and 3e-4 are both readable)
#   condition  empty, or an R expression that must be TRUE: of x, sel, v (the number),
#              tab (the whole table) and V("other key") (another number, unrounded).
#              Words in a claim that rest on the numbers ("all nine are negative",
#              "smaller than the interval") are written here, so that a recomputation
#              that breaks them stops this script.
#   claims     the claims (paper/outline.md) that quote the number, comma-separated
#   note       free text
#
# Writes, only when every row is valid:
#   paper/numbers.tex         \V{key} for LaTeX, the md5 of every table read, and
#                             \numbersstatus (fresh / STALE / unchecked here) for the footer
#   paper/numbers_values.tsv  key, the value as printed, the raw value, claims, table
#   paper/claims_fp.tsv       claim, fingerprint of the printed values of its numbers, keys.
#                             The fingerprint changes when a printed value changes, not when
#                             only digits beyond those printed change.
#   paper/outline_values.md   paper/outline.md with \V{key} replaced by the printed values
# and checks paper/outline.md: every \V{key} there is defined, and a key used in the row
# of claim Cn lists Cn in its claims (and every claim named in the spec is in the outline).
#
# The tables must be fresh: a table written by a step that check_fresh.R calls STALE or
# NO STAMP stops the run.  --allow-stale writes anyway and sets \numbersstatus to STALE.
# A step whose recorded files are not on this machine (UNCHECKED) gives "unchecked here".
#
# usage: Rscript paper/make_numbers.R [--allow-stale] [--show]
#        Rscript paper/make_numbers.R --check     exit 1 if the written files differ from
#                                                 what the spec and the tables give now
#        Rscript paper/make_numbers.R --selftest
# =============================================================================

get_dir_mn <- function() { a <- commandArgs(trailingOnly = FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)]); if (length(f)) dirname(normalizePath(f)) else getwd() }
source(file.path(get_dir_mn(), "fresh_lib.R"))

SPEC_COLS <- c("key", "table", "rows", "column", "agg", "format", "condition", "claims", "note")
MINUS <- "−"

read_spec <- function(f) {
  l <- readLines(f, warn = FALSE, encoding = "UTF-8"); l <- l[!grepl("^#", l) & nzchar(trimws(l))]
  s <- read.delim(textConnection(l), colClasses = "character", quote = "", na.strings = character(), check.names = FALSE)
  miss <- setdiff(SPEC_COLS, names(s)); if (length(miss)) stop("numbers_spec: missing columns: ", paste(miss, collapse = ", "))
  s[SPEC_COLS]
}

read_table_mn <- function(f) {
  if (grepl("\\.txt$", f)) return(data.frame(line = readLines(f, warn = FALSE, encoding = "UTF-8"), stringsAsFactors = FALSE))
  read.delim(f, stringsAsFactors = FALSE, check.names = FALSE, quote = "", na.strings = "NA")
}
# the number after a label in lines of a log ("folds: 10", "B 2000"); NA where the label is missing
log_num <- function(x, label) {
  m <- regmatches(x, regexec(paste0("(^|\\s)", label, ":?\\s+([-+]?[0-9.]+([eE][-+]?[0-9]+)?)(\\s|$)"), x, perl = TRUE))
  vapply(m, function(g) if (length(g)) as.numeric(g[3]) else NA_real_, 0)
}

split_claims <- function(x) { v <- trimws(strsplit(x, ",", fixed = TRUE)[[1]]); v[nzchar(v)] }

# the printed value: plain (outline, tsv) and LaTeX
format_value <- function(v, fmt) {
  if (fmt == "pval") return(format_value(v, if (v >= 0.001) "%.3f" else "sci1"))
  if (grepl("^sci[1-9]$", fmt)) {
    if (v == 0) return(list(plain = "0", latex = "0"))
    s <- formatC(v, format = "e", digits = as.integer(sub("sci", "", fmt)) - 1)
    m <- sub("e.*$", "", s); e <- as.integer(sub("^.*e", "", s))
    neg <- startsWith(m, "-"); m <- sub("^-", "", m)
    return(list(plain = paste0(if (neg) MINUS else "", m, "e", e),
                latex = sprintf("\\ensuremath{%s%s\\times10^{%d}}", if (neg) "-" else "", m, e)))
  }
  if (!grepl("^%[+]?[0-9]*(\\.[0-9]+)?[fd]$", fmt)) stop("unknown format '", fmt, "'")
  if (endsWith(fmt, "d")) { if (abs(v - round(v)) > 1e-9) stop("format ", fmt, " for a value that is not a whole number (", v, ")"); s <- sprintf(fmt, as.integer(round(v))) }
  else s <- sprintf(fmt, v)
  if (grepl("^[-+][0.]+$", s)) s <- sub("^[-+]", "", s)          # no sign on a printed zero
  neg <- startsWith(s, "-"); body <- sub("^-", "", s)
  list(plain = paste0(if (neg) MINUS else "", body), latex = paste0(if (neg) "\\ensuremath{-}" else "", body))
}

md5_file <- function(f) unname(tools::md5sum(f))
md5_text <- function(x) { f <- tempfile(); on.exit(unlink(f)); writeBin(charToRaw(enc2utf8(paste(x, collapse = "\n"))), f); md5_file(f) }

# ------------------------------------------------------------------ build --
# root: the pca24 directory.  Returns the values, the errors, and the tables' md5.
build_numbers <- function(root, spec) {
  err <- character(); add_err <- function(k, m) err <<- c(err, sprintf("%s: %s", k, m))
  dup <- unique(spec$key[duplicated(spec$key)]); for (k in dup) add_err(k, "key defined more than once")
  for (k in spec$key[!grepl("^[A-Za-z0-9._:-]+$", spec$key)]) add_err(k, "key may only contain letters, digits and . _ : -")
  tabs <- list(); md5s <- character()
  get_tab <- function(t) {
    if (is.null(tabs[[t]])) { f <- file.path(root, t); if (!file.exists(f)) return(NULL)
      tabs[[t]] <<- read_table_mn(f); md5s[t] <<- md5_file(f) }
    tabs[[t]]
  }
  res <- vector("list", nrow(spec)); env0 <- baseenv()
  for (i in seq_len(nrow(spec))) {
    s <- spec[i, ]; k <- s$key
    tab <- get_tab(s$table); if (is.null(tab)) { add_err(k, sprintf("table %s not found", s$table)); next }
    idx <- if (nzchar(s$rows)) tryCatch(eval(parse(text = s$rows), tab, env0), error = function(e) e) else rep(TRUE, nrow(tab))
    if (inherits(idx, "error")) { add_err(k, paste("rows:", conditionMessage(idx))); next }
    if (!is.logical(idx) || length(idx) != nrow(tab) || anyNA(idx)) { add_err(k, "rows must give TRUE/FALSE for every row"); next }
    if (!s$column %in% names(tab)) { add_err(k, sprintf("no column '%s' in %s", s$column, s$table)); next }
    x <- tab[[s$column]][idx]; sel <- tab[idx, , drop = FALSE]
    is_log <- grepl("\\.txt$", s$table)
    if (!is.numeric(x) && !(is_log && nzchar(s$agg))) { add_err(k, sprintf("column '%s' is not numeric%s", s$column, if (is_log) " (the lines of a log need an agg, such as log_num(x, \"folds\"))" else "")); next }
    if (!length(x)) { add_err(k, "no row selected"); next }
    if (anyNA(x)) { add_err(k, "a selected value is NA"); next }
    if (!nzchar(s$agg)) { if (length(x) != 1) { add_err(k, sprintf("%d rows selected, but no agg", length(x))); next }; v <- x }
    else { v <- tryCatch(eval(parse(text = s$agg), list(x = x, sel = sel, tab = tab, log_num = log_num), env0), error = function(e) e)
      if (inherits(v, "error")) { add_err(k, paste("agg:", conditionMessage(v))); next } }
    if (!is.numeric(v) && !is.logical(v) || length(v) != 1 || !is.finite(v)) { add_err(k, "the number is not one finite value"); next }
    v <- as.numeric(v)
    f <- tryCatch(format_value(v, s$format), error = function(e) e)
    if (inherits(f, "error")) { add_err(k, conditionMessage(f)); next }
    res[[i]] <- list(key = k, raw = v, plain = f$plain, latex = f$latex, x = x, sel = sel, tab = tab, n = length(x))
  }
  ok <- !vapply(res, is.null, TRUE)
  raw_of <- setNames(vapply(res[ok], `[[`, 0, "raw"), spec$key[ok])
  V <- function(key) { if (!key %in% names(raw_of)) stop("V(\"", key, "\"): no such key (or it failed)"); unname(raw_of[[key]]) }
  for (i in which(ok & nzchar(spec$condition))) {
    r <- res[[i]]
    c0 <- tryCatch(eval(parse(text = spec$condition[i]), list(x = r$x, sel = r$sel, v = r$raw, tab = r$tab, V = V), env0), error = function(e) e)
    if (inherits(c0, "error")) add_err(spec$key[i], paste("condition:", conditionMessage(c0)))
    else if (!isTRUE(c0)) add_err(spec$key[i], sprintf("condition does not hold: %s (value %s)", spec$condition[i], r$plain))
  }
  vals <- if (any(ok)) data.frame(key = spec$key[ok], value = vapply(res[ok], `[[`, "", "plain"), latex = vapply(res[ok], `[[`, "", "latex"),
                                  raw = signif(raw_of, 10), n_rows = vapply(res[ok], `[[`, 0L, "n"), claims = spec$claims[ok], table = spec$table[ok],
                                  stringsAsFactors = FALSE, row.names = NULL) else NULL
  list(values = vals, errors = err, md5 = if (length(md5s)) md5s[order(names(md5s), method = "radix")] else md5s)
}

claim_fingerprints <- function(vals) {
  cl <- do.call(rbind, lapply(seq_len(nrow(vals)), function(i) { c0 <- split_claims(vals$claims[i]); if (length(c0)) data.frame(claim = c0, key = vals$key[i], value = vals$value[i]) }))
  if (is.null(cl)) return(data.frame(claim = character(), fingerprint = character(), keys = character()))
  ids <- sort(unique(cl$claim), method = "radix")
  ord <- function(id) { m <- regmatches(id, regexec("^([A-Z]+)([0-9]+)(.*)$", id))[[1]]; if (length(m)) sprintf("%s%05d%s", m[2], as.integer(m[3]), m[4]) else id }
  ids <- ids[order(vapply(ids, ord, ""), method = "radix")]
  do.call(rbind, lapply(ids, function(id) { d <- cl[cl$claim == id, ]; o <- order(d$key, method = "radix")
    data.frame(claim = id, fingerprint = substr(md5_text(paste0(d$key[o], "=", d$value[o])), 1, 8), keys = paste(d$key[o], collapse = ","), stringsAsFactors = FALSE) }))
}

# ---------------------------------------------------------------- outline --
V_PATTERN <- "\\\\V\\{([^}]*)\\}"
# keys used in a line; in Markdown, code spans (`\V{name}` written as an example) are skipped
keys_in <- function(text) { text <- gsub("`[^`]*`", "``", text); m <- regmatches(text, gregexpr(V_PATTERN, text)); unlist(lapply(m, function(z) sub(V_PATTERN, "\\1", z))) }

check_outline <- function(lines, vals, spec) {
  err <- character()
  used <- keys_in(lines); for (k in setdiff(unique(used), vals$key)) err <- c(err, sprintf("outline: \\V{%s} is not defined (or failed)", k))
  ids <- character()
  for (l in lines) {
    m <- regmatches(l, regexec("^\\|\\s*([A-Z][0-9]+[a-z]?)\\s*\\|", l))[[1]]; if (!length(m)) next
    id <- m[2]; ids <- c(ids, id)
    for (k in intersect(unique(keys_in(l)), vals$key)) if (!id %in% split_claims(vals$claims[vals$key == k]))
      err <- c(err, sprintf("outline: %s quotes \\V{%s}, but the spec does not list %s for it", id, k, id))
  }
  for (id in setdiff(unique(unlist(lapply(spec$claims, split_claims))), ids)) err <- c(err, sprintf("spec: claim %s is not in the outline", id))
  err
}

render_outline <- function(lines, vals) {
  out <- lines
  for (i in seq_along(out)) { ks <- unique(keys_in(out[i])); for (k in intersect(ks, vals$key)) out[i] <- gsub(paste0("\\V{", k, "}"), vals$value[vals$key == k], out[i], fixed = TRUE) }
  c("<!-- generated by paper/make_numbers.R from paper/outline.md and paper/numbers_spec.tsv; do not edit -->", "", out)
}

# ------------------------------------------------------------------ write --
numbers_tex <- function(vals, md5, status) {
  c("% numbers.tex -- generated by paper/make_numbers.R from paper/numbers_spec.tsv; do not edit",
    "% tables read (md5):", sprintf("%%   %s  %s", names(md5), md5),
    "\\makeatletter",
    "\\providecommand*{\\V}[1]{\\@ifundefined{pcv@#1}{\\PackageError{numbers}{Undefined value `#1'}{paper/numbers_spec.tsv has no such key: add it and run paper/make_numbers.R}\\textbf{??}}{\\@nameuse{pcv@#1}}}",
    sprintf("\\providecommand*{\\numbersstatus}{}\\renewcommand*{\\numbersstatus}{%s}", status),
    sprintf("\\@namedef{pcv@%s}{%s}%% %s", vals$key, vals$latex, vals$claims),
    "\\makeatother")
}

write_lines_utf8 <- function(x, f) { con <- file(f, "wb"); on.exit(close(con)); writeBin(charToRaw(enc2utf8(paste0(paste(x, collapse = "\n"), "\n"))), con) }
tsv_lines <- function(d) { con <- textConnection("out", "w", local = TRUE); write.table(d, con, sep = "\t", quote = FALSE, row.names = FALSE); close(con); out }

# the step that writes each table, and that step's status (check_fresh.R)
table_status <- function(R, tables) {
  steps <- read_steps(R); own <- character()
  for (i in seq_len(nrow(steps))) { f <- expand_items(R, steps$outputs[i])$files; own[f] <- steps$step[i] }
  st <- check_all(R, steps)
  d <- data.frame(table = tables, step = "-", status = "NOT A STEP OUTPUT", stringsAsFactors = FALSE)
  for (j in seq_along(tables)) { f <- normalizePath(file.path(R$pca24, tables[j]), mustWork = FALSE)
    if (f %in% names(own)) { d$step[j] <- own[[f]]; d$status[j] <- st[[own[[f]]]]$status } }
  d
}
`%||%` <- function(a, b) if (is.null(a)) b else a

run_make <- function(R, allow_stale = FALSE, check = FALSE, show = FALSE) {
  paper <- file.path(R$pca24, "paper")
  spec <- read_spec(file.path(paper, "numbers_spec.tsv"))
  b <- build_numbers(R$pca24, spec)
  ol_file <- file.path(paper, "outline.md"); ol <- if (file.exists(ol_file)) readLines(ol_file, warn = FALSE, encoding = "UTF-8") else NULL
  err <- b$errors
  if (!is.null(ol) && !is.null(b$values)) err <- c(err, check_outline(ol, b$values, spec))
  ts <- table_status(R, unique(spec$table))
  for (t in ts$table[ts$status == "NOT A STEP OUTPUT"]) err <- c(err, sprintf("table %s is not an output of any step in paper/steps.tsv", t))
  stale <- ts[ts$status %in% c("STALE", "NO STAMP"), ]
  status <- if (nrow(stale)) "STALE" else if (any(ts$status == "UNCHECKED")) "unchecked here" else "fresh"
  if (nrow(stale)) { msg <- sprintf("table %s: step %s is %s (run Rscript paper/run_step.R stale)", stale$table, stale$step, stale$status)
    if (allow_stale) cat(paste0("WARNING ", msg), sep = "\n") else err <- c(err, msg) }
  if (length(err)) { cat(paste0("ERROR ", err), sep = "\n"); cat(sprintf("\n%d error(s); nothing written\n", length(err))); return(invisible(1L)) }
  files <- list(numbers.tex = numbers_tex(b$values, b$md5, status),
                numbers_values.tsv = tsv_lines(b$values[c("key", "value", "raw", "n_rows", "claims", "table")]),
                claims_fp.tsv = tsv_lines(claim_fingerprints(b$values)))
  if (!is.null(ol)) files$outline_values.md <- render_outline(ol, b$values)
  if (check) {
    diff <- names(files)[vapply(names(files), function(n) { f <- file.path(paper, n); !file.exists(f) || !identical(readLines(f, warn = FALSE, encoding = "UTF-8"), enc2utf8(files[[n]])) }, TRUE)]
    if (length(diff)) { cat(sprintf("OUT OF DATE: paper/%s (run Rscript paper/make_numbers.R)\n", diff), sep = ""); return(invisible(1L)) }
    cat(sprintf("numbers up to date: %d values, %d tables, status %s\n", nrow(b$values), length(b$md5), status)); return(invisible(0L))
  }
  for (n in names(files)) write_lines_utf8(files[[n]], file.path(paper, n))
  if (show) { d <- b$values; for (i in seq_len(nrow(d))) cat(sprintf("%-40s %12s   %s\n", d$key[i], d$value[i], d$claims[i])) }
  cat(sprintf("wrote paper/numbers.tex, numbers_values.tsv, claims_fp.tsv%s: %d values from %d tables, status %s\n",
              if (!is.null(ol)) ", outline_values.md" else "", nrow(b$values), length(b$md5), status))
  invisible(0L)
}

# --------------------------------------------------------------- selftest --
selftest_numbers <- function() {
  root <- tempfile("num"); p <- file.path(root, "pca24"); dir.create(file.path(p, "out", "s1"), recursive = TRUE); dir.create(file.path(p, "paper"))
  t1 <- data.frame(model = c("a", "a", "b", "b"), group = c("all", "x", "all", "x"), AUC = c(0.6094, 0.55, 0.7361, 0.70),
                   diff = c(-0.0114, 0.002, -0.0153, -0.0001), p = c(0.001, 0.2, 1e-6, 0.5))
  write.table(t1, file.path(p, "out", "s1", "t.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  mk <- function(...) { r <- list(...); d <- as.data.frame(lapply(setNames(SPEC_COLS, SPEC_COLS), function(c) as.character(r[[c]] %||% "")), stringsAsFactors = FALSE); d }
  S <- function(...) do.call(rbind, list(...))
  run <- function(spec) build_numbers(p, spec)
  one <- mk(key = "auc.a", table = "out/s1/t.tsv", rows = 'model == "a" & group == "all"', column = "AUC", format = "%.3f", claims = "C6")
  ok <- c(one_row = identical(run(one)$values$value, "0.609"))
  ok["two_rows_need_agg"] <- any(grepl("2 rows selected", run(mk(key = "k", table = "out/s1/t.tsv", rows = 'group == "all"', column = "AUC", format = "%.3f"))$errors))
  ok["no_row"] <- any(grepl("no row selected", run(mk(key = "k", table = "out/s1/t.tsv", rows = 'model == "z"', column = "AUC", format = "%.3f"))$errors))
  ok["missing_column"] <- any(grepl("no column 'auc'", run(mk(key = "k", table = "out/s1/t.tsv", column = "auc", agg = "max(x)", format = "%.3f"))$errors))
  ok["missing_table"] <- any(grepl("not found", run(mk(key = "k", table = "out/s1/u.tsv", column = "AUC", format = "%.3f"))$errors))
  r <- run(S(mk(key = "auc.min", table = "out/s1/t.tsv", column = "AUC", agg = "min(x)", format = "%.3f"),
             mk(key = "n.neg", table = "out/s1/t.tsv", column = "diff", agg = "sum(x < 0)", format = "%d"),
             mk(key = "d.a", table = "out/s1/t.tsv", rows = 'model == "a" & group == "all"', column = "diff", format = "%+.3f"),
             mk(key = "d.tiny", table = "out/s1/t.tsv", rows = 'model == "b" & group == "x"', column = "diff", format = "%.3f"),
             mk(key = "p.b", table = "out/s1/t.tsv", rows = 'model == "b" & group == "all"', column = "p", format = "sci2"),
             mk(key = "p.pv", table = "out/s1/t.tsv", rows = 'model == "b" & group == "all"', column = "p", format = "pval"),
             mk(key = "a.pv", table = "out/s1/t.tsv", rows = 'model == "a" & group == "all"', column = "AUC", format = "pval"),
             mk(key = "span", table = "out/s1/t.tsv", column = "AUC", agg = "max(sel$AUC - sel$diff)", format = "%.3f"),
             mk(key = "vs.other", table = "out/s1/t.tsv", rows = 'group == "x"', column = "AUC", agg = 'sum(x < tab$AUC[tab$group == "all"][match(sel$model, tab$model[tab$group == "all"])])', format = "%d")))
  v <- setNames(r$values$value, r$values$key); lx <- setNames(r$values$latex, r$values$key)
  ok["agg_min"] <- identical(v[["auc.min"]], "0.550")
  ok["agg_count"] <- identical(v[["n.neg"]], "3")
  ok["minus_sign"] <- identical(v[["d.a"]], paste0(MINUS, "0.011")) && identical(lx[["d.a"]], "\\ensuremath{-}0.011")
  ok["no_minus_on_zero"] <- identical(v[["d.tiny"]], "0.000")
  ok["sci"] <- identical(v[["p.b"]], "1.0e-6") && identical(lx[["p.b"]], "\\ensuremath{1.0\\times10^{-6}}")
  ok["pval"] <- identical(v[["p.pv"]], "1e-6") && identical(lx[["p.pv"]], "\\ensuremath{1\\times10^{-6}}") && grepl("^0[.][0-9]{3}$", v[["a.pv"]])
  ok["agg_uses_rows"] <- identical(v[["span"]], "0.751")
  ok["agg_uses_table"] <- identical(v[["vs.other"]], "2")
  ok["condition_holds"] <- !length(run(mk(key = "k", table = "out/s1/t.tsv", rows = 'group == "all"', column = "diff", agg = "max(x)", format = "%.3f", condition = "all(x < 0)"))$errors)
  ok["condition_fails"] <- any(grepl("condition does not hold", run(mk(key = "k", table = "out/s1/t.tsv", column = "diff", agg = "max(x)", format = "%.3f", condition = "all(x < 0)"))$errors))
  ok["condition_other_key"] <- !length(run(S(one, mk(key = "auc.b", table = "out/s1/t.tsv", rows = 'model == "b" & group == "all"', column = "AUC", format = "%.3f", condition = 'v > V("auc.a")')))$errors) &&
    any(grepl("condition does not hold", run(S(one, mk(key = "auc.b", table = "out/s1/t.tsv", rows = 'model == "b" & group == "all"', column = "AUC", format = "%.3f", condition = 'v < V("auc.a")')))$errors))
  ok["duplicate_key"] <- any(grepl("more than once", run(S(one, one))$errors))
  ok["bad_key"] <- any(grepl("may only contain", run(mk(key = "a b", table = "out/s1/t.tsv", rows = 'model == "a" & group == "all"', column = "AUC", format = "%.3f"))$errors))
  ok["bad_format"] <- any(grepl("unknown format", run(mk(key = "k", table = "out/s1/t.tsv", rows = 'model == "a" & group == "all"', column = "AUC", format = "%s"))$errors))
  writeLines(c("script.R   2026-01-01   folds 10  reps 5  seed 1", "in: /a/b  bootstrap: 2000  seed: 1", "other line"), file.path(p, "out", "s1", "log.txt"))
  rl <- run(S(mk(key = "folds", table = "out/s1/log.txt", rows = 'grepl("folds", line)', column = "line", agg = 'log_num(x, "folds")', format = "%d", condition = 'v == V("boot") / 200'),
              mk(key = "boot", table = "out/s1/log.txt", rows = 'grepl("bootstrap", line)', column = "line", agg = 'log_num(x, "bootstrap")', format = "%d")))
  ok["log_number"] <- !length(rl$errors) && identical(setNames(rl$values$value, rl$values$key)[c("folds", "boot")], c(folds = "10", boot = "2000"))
  ok["log_needs_agg"] <- any(grepl("need an agg", run(mk(key = "k", table = "out/s1/log.txt", rows = 'grepl("folds", line)', column = "line", format = "%d"))$errors))
  ok["log_label_missing"] <- any(grepl("not one finite value", run(mk(key = "k", table = "out/s1/log.txt", rows = 'grepl("other", line)', column = "line", agg = 'log_num(x, "folds")', format = "%d"))$errors))
  ok["log_two_lines"] <- any(grepl("not one finite value", run(mk(key = "k", table = "out/s1/log.txt", rows = 'grepl("seed", line)', column = "line", agg = 'log_num(x, "seed")', format = "%d"))$errors))
  ok["not_whole"] <- any(grepl("not a whole number", run(mk(key = "k", table = "out/s1/t.tsv", rows = 'model == "a" & group == "all"', column = "AUC", format = "%d"))$errors))
  # fingerprints: change with the printed value only
  fp <- function() claim_fingerprints(run(one)$values)$fingerprint
  f0 <- fp(); t2 <- t1; t2$AUC[1] <- 0.60941; write.table(t2, file.path(p, "out", "s1", "t.tsv"), sep = "\t", quote = FALSE, row.names = FALSE); f1 <- fp()
  t2$AUC[1] <- 0.6104; write.table(t2, file.path(p, "out", "s1", "t.tsv"), sep = "\t", quote = FALSE, row.names = FALSE); f2 <- fp()
  ok["fp_same_when_print_same"] <- identical(f0, f1); ok["fp_changes_with_print"] <- !identical(f0, f2)
  write.table(t1, file.path(p, "out", "s1", "t.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  # outline checks and rendering
  vals <- run(one)$values
  ol <- c("| C6 | claim | `out/s1/t.tsv` | AUC \\V{auc.a} | x |", "| C7 | other | — | \\V{auc.a} | |", "| C8 | more | — | \\V{nokey} | |", "- an example in a code span: `\\V{name}`")
  e <- check_outline(ol, vals, one)
  ok["outline_undefined_key"] <- any(grepl("nokey\\} is not defined", e)) && !any(grepl("\\{name\\}", e))
  ok["outline_claim_not_listed"] <- any(grepl("C7 quotes", e)) && !any(grepl("C6 quotes", e))
  ok["spec_claim_not_in_outline"] <- any(grepl("claim C9 is not in the outline", check_outline(ol[1], vals, transform(one, claims = "C6,C9"))))
  ok["outline_render"] <- identical(render_outline(ol[1], vals)[3], "| C6 | claim | `out/s1/t.tsv` | AUC 0.609 | x |")
  # numbers.tex
  tex <- numbers_tex(vals, run(one)$md5, "fresh")
  ok["tex_value"] <- any(tex == "\\@namedef{pcv@auc.a}{0.609}% C6") && any(grepl(md5_file(file.path(p, "out", "s1", "t.tsv")), tex, fixed = TRUE))
  # tables must come from a fresh step
  dir.create(file.path(p, "R")); dir.create(file.path(p, "data"))
  file.copy(file.path(p, "out", "s1", "t.tsv"), file.path(p, "data", "t.tsv"))
  writeLines(c('dir.create("out/s1", recursive = TRUE, showWarnings = FALSE)', 'invisible(file.copy("data/t.tsv", "out/s1/t.tsv", overwrite = TRUE))'), file.path(p, "R", "a.R"))
  writeLines("name\tquantity\tevaluator\tsetting\tsetting_label\treader\tglobs", file.path(p, "sources.tsv"))
  writeLines(c("step\tscript\targs\tinputs\toutputs\tafter", "s1\tR/a.R\t\tdata/t.tsv\tout/s1/\t-"), file.path(p, "paper", "steps.tsv"))
  writeLines(c(paste(SPEC_COLS, collapse = "\t"), paste(unlist(one), collapse = "\t")), file.path(p, "paper", "numbers_spec.tsv"))
  writeLines(ol[1], file.path(p, "paper", "outline.md"))
  R <- fresh_root(p)
  q <- function(expr) { o <- capture.output(r <- expr); attr(r, "out") <- o; r }
  r1 <- q(run_make(R)); ok["stale_table_refused"] <- r1 == 1 && any(grepl("NO STAMP", attr(r1, "out"))) && !file.exists(file.path(p, "paper", "numbers.tex"))
  r2 <- q(run_make(R, allow_stale = TRUE)); ok["allow_stale_writes"] <- r2 == 0 && any(grepl("\\{STALE\\}", readLines(file.path(p, "paper", "numbers.tex"))))
  r3 <- q(run_make(R, check = TRUE)); ok["check_refuses_stale_table"] <- r3 == 1
  source(file.path(get_dir_mn(), "run_step.R"), local = TRUE)
  invisible(capture.output(run_one(R, read_steps(R)[1, ])))
  r4 <- q(run_make(R)); r5 <- q(run_make(R, check = TRUE))
  ok["fresh_writes_then_check_ok"] <- r4 == 0 && r5 == 0 && any(grepl("\\{fresh\\}", readLines(file.path(p, "paper", "numbers.tex"))))
  writeLines(sub("AUC \\\\V\\{auc.a\\}", "AUC \\\\V{auc.a} (edited)", ol[1]), file.path(p, "paper", "outline.md"))
  r6 <- q(run_make(R, check = TRUE)); ok["check_sees_outline_edit"] <- r6 == 1 && any(grepl("OUT OF DATE: paper/outline_values.md", attr(r6, "out")))
  d2 <- read.delim(file.path(p, "data", "t.tsv")); d2$AUC[1] <- 0.7; write.table(d2, file.path(p, "data", "t.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  r7 <- q(run_make(R, check = TRUE)); ok["input_change_makes_table_stale"] <- r7 == 1 && any(grepl("step s1 is STALE", attr(r7, "out")))
  unlink(root, recursive = TRUE)
  print(ok); if (!all(ok)) quit(status = 1); cat("selftest OK\n")
}

main_numbers <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  Sys.setlocale("LC_CTYPE", "C.UTF-8")
  if ("--selftest" %in% a) return(selftest_numbers())
  R <- fresh_root(dirname(get_dir_mn()))
  st <- run_make(R, allow_stale = "--allow-stale" %in% a, check = "--check" %in% a, show = "--show" %in% a)
  if (st != 0) quit(status = 1)
}

if (sys.nframe() == 0) main_numbers()
