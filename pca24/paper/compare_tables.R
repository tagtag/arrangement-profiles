#!/usr/bin/env Rscript
# =============================================================================
# compare_tables.R -- did a rerun change the numbers of an output table, or
# only how they are written?
#
# Compares each .tsv file with its version in a git revision (default HEAD).
# Rows are matched by their non-numeric columns (with an occurrence number when
# a key repeats), so a change of row order alone is reported as such.
# A difference is measured against the largest magnitude in its column (old and
# new tables together): a value that is zero up to rounding (a variance that
# must vanish, a mean of a centred quantity) carries only the rounding noise of
# the other values in the column, and its own relative change means nothing.
#   SAME        identical file
#   ORDER       the same rows and numbers, in another order
#   DIGITS      the same rows; every |old - new| <= tol x (column scale)
#   CHANGED     rows added or removed, or a number differs by more
# For each numeric column with a difference: the largest absolute difference and
# the largest difference over the column scale; "*" marks columns beyond tol.
# --show lists every number beyond tol (row key, column, old, new), so that the
# places where an old value was quoted can be found and corrected.
#
# usage: Rscript paper/compare_tables.R [--rev HEAD] [--tol 1e-8] [--show] FILE.tsv ...
#        Rscript paper/compare_tables.R --selftest
# Exit status 1 if any file is CHANGED.
# =============================================================================

read_tab <- function(lines) read.delim(textConnection(lines), stringsAsFactors = FALSE, check.names = FALSE, na.strings = c("NA", ""))

compare_tab <- function(old, new, tol = 1e-8) {
  if (identical(old, new)) return(list(verdict = "SAME", detail = character(), cells = NULL))
  num <- names(new)[vapply(new, is.numeric, TRUE)]; key <- setdiff(names(new), num)
  if (!identical(sort(names(old)), sort(names(new)))) return(list(verdict = "CHANGED", detail = "columns differ", cells = NULL))
  mk <- function(d) { k <- if (length(key)) do.call(paste, c(d[key], sep = " | ")) else rep("", nrow(d)); paste(k, ave(seq_along(k), k, FUN = seq_along), sep = " #") }
  ko <- mk(old); kn <- mk(new)
  det <- character(); cells <- list()
  if (length(setdiff(ko, kn)) || length(setdiff(kn, ko)))
    return(list(verdict = "CHANGED", detail = sprintf("rows only in the old table %d, only in the new table %d", length(setdiff(ko, kn)), length(setdiff(kn, ko))), cells = NULL))
  o <- old[match(kn, ko), , drop = FALSE]
  worst <- 0
  for (cn in num) {
    a <- as.numeric(o[[cn]]); b <- as.numeric(new[[cn]])
    if (!identical(is.na(a), is.na(b))) { det <- c(det, sprintf("* %s: missing values differ", cn)); worst <- Inf; next }
    k <- !is.na(a); if (!any(k)) next
    d <- abs(a - b); d[!k] <- 0; sc <- max(abs(c(a[k], b[k]))); if (sc == 0) sc <- 1
    r <- d / sc; ad <- max(d); rd <- max(r)
    if (ad > 0) det <- c(det, sprintf("%s %s: max abs %.3g, max over column scale (%.3g) %.3g", if (rd > tol) "*" else " ", cn, ad, sc, rd))
    if (rd > tol) { j <- which(r > tol); cells[[cn]] <- data.frame(row = kn[j], column = cn, old = a[j], new = b[j], stringsAsFactors = FALSE) }
    worst <- max(worst, rd)
  }
  same_order <- identical(ko, kn)
  verdict <- if (worst > tol) "CHANGED" else if (worst > 0) "DIGITS" else if (!same_order) "ORDER" else "SAME"
  if (!same_order) det <- c("  rows in another order", det)
  list(verdict = verdict, detail = det, cells = if (length(cells)) do.call(rbind, cells) else NULL)
}

selftest_cmp <- function() {
  a <- data.frame(g = c("x", "y", "y"), v = c(1, 2, 3), w = c(0.5, NA, 1))
  ok <- c(same = compare_tab(a, a)$verdict == "SAME",
          order = compare_tab(a, a[c(2, 1, 3), ])$verdict == "ORDER",
          repeated_key_order_kept = compare_tab(a, a[c(1, 3, 2), ])$verdict == "CHANGED",
          digits = compare_tab(a, transform(a, v = v * (1 + 1e-12)))$verdict == "DIGITS",
          changed = compare_tab(a, transform(a, v = v * 1.01))$verdict == "CHANGED",
          row_added = compare_tab(a, rbind(a, data.frame(g = "z", v = 4, w = 1)))$verdict == "CHANGED",
          na_differs = compare_tab(a, transform(a, w = c(0.5, 1, 1)))$verdict == "CHANGED",
          zero_noise = compare_tab(transform(a, v = c(1, 3e-33, 2)), transform(a, v = c(1, 5e-34, 2)))$verdict == "DIGITS",
          small_value_real_change = compare_tab(transform(a, v = c(1, 1e-4, 2)), transform(a, v = c(1, 2e-4, 2)))$verdict == "CHANGED",
          cells_listed = identical(compare_tab(a, transform(a, v = c(1, 2.5, 3)))$cells$new, 2.5))
  print(ok); if (!all(ok)) quit(status = 1); cat("selftest OK\n")
}

main_cmp <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  if ("--selftest" %in% a) return(selftest_cmp())
  opt <- function(k, def) { i <- match(k, a); if (is.na(i)) def else a[i + 1] }
  rev <- opt("--rev", "HEAD"); tol <- as.numeric(opt("--tol", "1e-8")); show <- "--show" %in% a
  drop <- c(unlist(lapply(c("--rev", "--tol"), function(k) { i <- match(k, a); if (is.na(i)) integer() else c(i, i + 1) })), which(a == "--show"))
  files <- if (length(drop)) a[-drop] else a
  n <- c(SAME = 0, ORDER = 0, DIGITS = 0, CHANGED = 0, `NOT IN REV` = 0)
  for (f in files) {
    old <- tryCatch(suppressWarnings(system2("git", c("show", paste0(rev, ":./", f)), stdout = TRUE, stderr = FALSE)), error = function(e) character())
    if (!length(old) || !is.null(attr(old, "status"))) { cat(sprintf("%-60s NOT IN %s\n", f, rev)); n["NOT IN REV"] <- n["NOT IN REV"] + 1; next }
    r <- compare_tab(read_tab(old), read_tab(readLines(f, warn = FALSE)), tol)
    cat(sprintf("%-60s %s\n", f, r$verdict)); for (d in r$detail) cat("     ", d, "\n")
    if (show && !is.null(r$cells)) for (i in seq_len(nrow(r$cells)))
      cat(sprintf("        %s  [%s]  %.6g -> %.6g\n", r$cells$row[i], r$cells$column[i], r$cells$old[i], r$cells$new[i]))
    n[r$verdict] <- n[r$verdict] + 1
  }
  cat(sprintf("\n%s  (tol %g of the column scale, against %s)\n", paste(sprintf("%s %d", names(n), n), collapse = ", "), tol, rev))
  if (n["CHANGED"] > 0) quit(status = 1)
}

if (sys.nframe() == 0) main_cmp()
