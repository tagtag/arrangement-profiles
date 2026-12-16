#!/usr/bin/env Rscript
# =============================================================================
# build.R -- the numbers, the checks, then LaTeX, in that order
#
#   Rscript paper/build.R            a draft: numbers from stale tables are allowed but marked
#                                    STALE; failed checks are reported and shown in the footer
#   Rscript paper/build.R --final    the version to share or submit: stops before LaTeX if a
#                                    table is stale, a check fails, a claim has no paragraph, or
#                                    pca24/ has uncommitted changes
#        Rscript paper/build.R --selftest
#
# Writes paper/build_info.tex with \buildfooter (commit, "+" for uncommitted changes, the
# status of the numbers, the result of the checks, the date), printed at the bottom of
# every page, then runs latexmk in paper/ with the output in paper/build/ (if latexmk is
# installed on this machine; Overleaf compiles the same files).  build_info.tex and
# build/ are not committed (paper/.gitignore).
# =============================================================================

get_dir <- function() { a <- commandArgs(trailingOnly = FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)]); if (length(f)) dirname(normalizePath(f)) else getwd() }
PAPER_DIR <- get_dir()
source(file.path(PAPER_DIR, "check_paper.R"))     # run_paper_checks, report_paper, run_make, fresh_lib.R (main guarded)

tex_escape <- function(x) gsub("([#$%&_{}])", "\\\\\\1", x)

build_footer <- function(commit, dirty, numbers, n_err, date) {
  tex_escape(sprintf("commit %s%s / numbers %s / checks %s / %s", commit, if (dirty) "+" else "", numbers,
                     if (n_err == 0) "passed" else sprintf("FAILED (%d)", n_err), date))
}

numbers_status <- function(paper) {
  l <- readLines(file.path(paper, "numbers.tex"), warn = FALSE)
  m <- regmatches(l, regexec("renewcommand\\*\\{\\\\numbersstatus\\}\\{([^}]*)\\}", l)); m <- Filter(length, m)
  if (length(m)) m[[1]][2] else "unknown"
}

run_build <- function(R, final = FALSE) {
  paper <- file.path(R$pca24, "paper")
  cat("== numbers\n"); rc <- run_make(R, allow_stale = !final)
  if (rc != 0) { cat("\nBUILD STOPPED: the numbers could not be made (see above)\n"); return(1L) }
  cat("\n== checks\n"); n <- report_paper(run_paper_checks(R, final = final))
  git <- function(...) tryCatch(suppressWarnings(system2("git", c("-C", R$pca24, ...), stdout = TRUE, stderr = FALSE)), error = function(e) character())
  commit <- git("rev-parse", "--short", "HEAD"); commit <- if (length(commit)) commit[1] else "unknown"
  dirty <- length(git("status", "--porcelain", "--", ".")) > 0
  st <- numbers_status(paper)
  if (final && (n > 0 || st != "fresh" || dirty)) {
    cat(sprintf("\nBUILD STOPPED (--final): %s\n", paste(c(if (n > 0) sprintf("%d failed check(s)", n), if (st != "fresh") paste("numbers", st),
                                                            if (dirty) "uncommitted changes in pca24/"), collapse = ", "))); return(1L) }
  footer <- build_footer(commit, dirty, st, n, format(Sys.Date()))
  writeLines(c("% build_info.tex -- written by paper/build.R; not committed", sprintf("\\providecommand*{\\buildfooter}{}\\renewcommand*{\\buildfooter}{%s}", footer)),
             file.path(paper, "build_info.tex"))
  cat(sprintf("\n== LaTeX  (footer: %s)\n", footer))
  if (!nzchar(Sys.which("latexmk"))) { cat("latexmk is not installed here: paper/build_info.tex written; compile elsewhere (Overleaf)\n"); return(if (n > 0) 1L else 0L) }
  old <- setwd(paper); on.exit(setwd(old))
  for (m in c("main", if (file.exists("main_tmlr.tex")) "main_tmlr", if (file.exists("main_neuro.tex")) "main_neuro")) {   # the version with the authors, the anonymous TMLR version and the Neurocomputing version
    lx <- system2("latexmk", c("-pdf", "-interaction=nonstopmode", "-halt-on-error", "-outdir=build", paste0(m, ".tex")), stdout = TRUE, stderr = TRUE)
    st_l <- attr(lx, "status"); if (!is.null(st_l) && st_l != 0) { cat(tail(lx, 30), sep = "\n"); cat(sprintf("\nLaTeX FAILED (paper/build/%s.log)\n", m)); return(1L) }
    w <- grep("Warning|undefined", readLines(file.path("build", paste0(m, ".log")), warn = FALSE), value = TRUE)
    cat(sprintf("paper/build/%s.pdf written%s\n", m, if (length(w)) sprintf("; %d LaTeX warning line(s) in paper/build/%s.log", length(w), m) else ""))
  }
  if (n > 0) 1L else 0L
}

selftest_build <- function() {
  ok <- c(footer = identical(build_footer("0b018e8", TRUE, "fresh", 0, "2026-12-07"), "commit 0b018e8+ / numbers fresh / checks passed / 2026-12-07"),
          footer_failed = identical(build_footer("abc", FALSE, "STALE", 3, "d"), "commit abc / numbers STALE / checks FAILED (3) / d"),
          escape = identical(tex_escape("a_b 50% #1"), "a\\_b 50\\% \\#1"))
  d <- tempfile(); dir.create(d); writeLines(c("x", "\\providecommand*{\\numbersstatus}{}\\renewcommand*{\\numbersstatus}{unchecked here}"), file.path(d, "numbers.tex"))
  ok["numbers_status"] <- identical(numbers_status(d), "unchecked here"); unlink(d, recursive = TRUE)
  print(ok); if (!all(ok)) quit(status = 1); cat("selftest OK\n")
}

main_build <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  if ("--selftest" %in% a) return(selftest_build())
  rc <- run_build(fresh_root(dirname(PAPER_DIR)), final = "--final" %in% a)
  if (rc != 0) quit(status = 1)
}

if (sys.nframe() == 0) main_build()
