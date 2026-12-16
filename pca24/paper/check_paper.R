#!/usr/bin/env Rscript
# =============================================================================
# check_paper.R -- every check of the paper, in one command.  Run it after each
# rewrite or addition (paper/build.R runs it before LaTeX).
#
#   1. glossary              paper/glossary.md itself (check_glossary.R)
#   2. wording               banned wordings in paper/outline.md, revisions.md (Japanese)
#                            and in the English READMEs (pca24/README.md, the README at the top of the repository
#                            and paper/README_supplement.md)
#                            and paper/sec_*.tex (English) (check_terms.R)
#   3. tables                no analysis step is STALE or NO STAMP (check_fresh.R)
#   4. numbers               paper/numbers.tex and the others are what the spec and the
#                            tables give now (make_numbers.R --check)
#   5. number names          every \V{name} in sec_*.tex is defined
#   6. bare numbers          no number typed into sec_*.tex (allowed: paper/allowed_numbers.tsv)
#   7. paragraphs            every paragraph with prose has % claim:; the claims are in the
#                            outline; the fingerprints are current (paper/claims_fp.tsv);
#                            every \V{name} in a paragraph belongs to one of its claims
#   8. Methods               every paragraph of sec_methods.tex has % src:; the files and
#                            functions exist; their checksums are current
#   9. coverage              claims of the outline that no paragraph states
#                            (a note; an error with --final)
#  10. paragraph plan        the table "## 段落の設計" of paper/outline.md: every paragraph
#                            with prose has % para: NAME; the paragraphs follow the plan's
#                            order (files in the order of main.tex); their claims are the
#                            plan's; a word the plan first uses in paragraph P appears in no
#                            paragraph before P, and does appear in P (the abstract and the
#                            introduction preview later words and are exempt from the first
#                            half; see PREVIEW_FILES in paper_lib.R).  Paragraphs of the
#                            plan not yet written: a note (an error with --final)
#  11. the other main files main_tmlr.tex (the anonymous TMLR version) reads the sections of
#                            main.tex in the same order, with sec_backmatter_anon for
#                            sec_backmatter; main_neuro.tex (the Neurocomputing version)
#                            reads them all in the same order; both have the title of main.tex
# Tags: see paper_lib.R.  A stale fingerprint or checksum is fixed by re-reading the
# paragraph and then  Rscript paper/stamp.R FILE:LINE  (which records it in revisions.md).
#
# usage: Rscript paper/check_paper.R [--final]
#        Rscript paper/check_paper.R --selftest
# Exit status 1 if there is any error.
# =============================================================================

get_dir <- function() { a <- commandArgs(trailingOnly = FALSE); f <- sub("^--file=", "", a[grep("^--file=", a)]); if (length(f)) dirname(normalizePath(f)) else getwd() }
PAPER_DIR <- get_dir()
source(file.path(PAPER_DIR, "check_terms.R"))      # read_glossary, check_glossary, glossary_lists, check_file (mains guarded)
source(file.path(PAPER_DIR, "make_numbers.R"))     # run_make, keys_in, read_spec, fresh_lib.R (main guarded)
source(file.path(PAPER_DIR, "paper_lib.R"))

outline_ids <- function(lines) {
  m <- regmatches(lines, regexec("^\\|\\s*([A-Z][0-9]+[a-z]?)\\s*\\|", lines)); unique(vapply(Filter(length, m), `[`, "", 2))
}

# checks 5-8 for one LaTeX file.  ctx: ids (outline), fp (claim -> fingerprint),
# key_claims (key -> its claims), root (pca24/), methods (TRUE for sec_methods.tex)
check_tex <- function(lines, file, ctx, allowed) {
  err <- character(); add <- function(ln, msg) err <<- c(err, sprintf("%s:%d: %s", file, ln, msg))
  for (b in bare_numbers(lines, allowed)) { p <- regmatches(b, regexec("^([0-9]+): (.*)$", b))[[1]]
    add(as.integer(p[2]), sprintf("bare number(s) %s: use \\V{name}, or add a pattern with its reason to paper/allowed_numbers.tsv", p[3])) }
  for (k in setdiff(unique(keys_in(tex_strip_comment(lines))), names(ctx$key_claims)))
    add(grep(paste0("\\V{", k, "}"), lines, fixed = TRUE)[1], sprintf("\\V{%s} is not defined (paper/numbers_spec.tsv)", k))
  stated <- character()
  for (p in tex_paragraphs(lines, file)) {
    if (!p$prose && is.null(p$claims)) next
    if (is.null(p$claims)) { add(p$start, "paragraph without % claim: (use % claim: - for one that states no claim)"); next }
    cl <- p$claims
    for (j in which(is.na(cl$claim))) add(cl$line[j], sprintf("cannot read the claim tag '%s'", cl$raw[j]))
    cl <- cl[!is.na(cl$claim) & cl$claim != "-", , drop = FALSE]
    for (j in seq_len(nrow(cl))) {
      id <- cl$claim[j]; cur <- ctx$fp[id]
      if (!id %in% ctx$ids) { add(cl$line[j], sprintf("claim %s is not in paper/outline.md", id)); next }
      stated <- c(stated, id)
      if (is.na(cur)) { if (!is.na(cl$fp[j])) add(cl$line[j], sprintf("claim %s quotes no numbers: remove @%s", id, cl$fp[j])) }
      else if (is.na(cl$fp[j])) add(cl$line[j], sprintf("claim %s has no fingerprint: check the paragraph, then Rscript paper/stamp.R %s:%d", id, file, cl$line[j]))
      else if (cl$fp[j] != cur) add(cl$line[j], sprintf("claim %s: the paragraph was written against other values (@%s, now @%s): re-read it, then Rscript paper/stamp.R %s:%d", id, cl$fp[j], cur, file, cl$line[j]))
    }
    for (k in intersect(unique(keys_in(p$text)), names(ctx$key_claims)))
      if (!length(intersect(ctx$key_claims[[k]], cl$claim))) add(p$start, sprintf("\\V{%s} belongs to %s, not to the claims of this paragraph (%s)", k,
                                                                     paste(ctx$key_claims[[k]], collapse = ","), if (nrow(cl)) paste(cl$claim, collapse = ",") else "-"))
    if (isTRUE(ctx$methods) && p$prose) {
      if (is.null(p$srcs)) add(p$start, "Methods paragraph without % src: (use % src: - for one that describes no code)")
      s <- p$srcs; if (!is.null(s)) s <- s[s$file != "-", , drop = FALSE]
      for (j in seq_len(NROW(s))) {
        if (is.na(s$fun[j])) { add(s$line[j], sprintf("cannot read the src tag '%s' (file, function or -, @checksum)", s$raw[j])); next }
        path <- file.path(ctx$root, s$file[j]); cur <- if (file.exists(path)) fun_md5(path, s$fun[j]) else NA
        if (!file.exists(path)) add(s$line[j], sprintf("source %s not found", s$file[j]))
        else if (is.na(cur)) add(s$line[j], sprintf("function %s not found in %s", s$fun[j], s$file[j]))
        else if (is.na(s$md5[j])) add(s$line[j], sprintf("src %s %s has no checksum: check the paragraph against the code, then Rscript paper/stamp.R %s:%d", s$file[j], s$fun[j], file, s$line[j]))
        else if (s$md5[j] != cur) add(s$line[j], sprintf("src %s %s changed since the paragraph was checked (@%s, now @%s): re-read it against the code, then Rscript paper/stamp.R %s:%d", s$file[j], s$fun[j], s$md5[j], cur, file, s$line[j]))
      }
    }
  }
  list(errors = err, stated = unique(stated))
}

tex_files <- function(paper) sort(list.files(paper, "^sec_.*\\.tex$", full.names = TRUE), method = "radix")

# the sec_*.tex files in the order main.tex reads them (any others after them)
tex_files_in_order <- function(paper) {
  m <- tex_strip_comment(readLines(file.path(paper, "main.tex"), warn = FALSE))
  inp <- regmatches(m, regexec("\\\\input\\{(sec_[^}]+)\\}", m)); f <- vapply(Filter(length, inp), `[`, "", 2)
  f <- file.path(paper, paste0(sub("\\.tex$", "", f), ".tex")); f <- f[file.exists(f)]
  c(f, setdiff(tex_files(paper), f))
}

# main_tmlr.tex (the anonymous TMLR version) must read the sections of main.tex in the same order,
# with sec_backmatter_anon in place of sec_backmatter (anon = TRUE); main_neuro.tex (the Neurocomputing
# version) must read them all in the same order (anon = FALSE); both must have the title of main.tex
tex_inputs <- function(lines) { m <- tex_strip_comment(lines); inp <- regmatches(m, regexec("\\\\input\\{(sec_[^}]+)\\}", m))
  sub("\\.tex$", "", vapply(Filter(length, inp), `[`, "", 2)) }
tex_title <- function(lines) sub("^.*\\\\title\\{(.*)\\}\\s*$", "\\1", grep("\\\\title\\{", tex_strip_comment(lines), value = TRUE))
check_mains <- function(main, other, name = "main_tmlr.tex", anon = TRUE) {
  if (is.null(other)) return(character())
  want <- tex_inputs(main); if (anon) want <- sub("^sec_backmatter$", "sec_backmatter_anon", want)
  got <- tex_inputs(other); e <- character()
  if (!identical(want, got)) e <- sprintf("%s reads %s; main.tex asks for %s", name, paste(got, collapse = " "), paste(want, collapse = " "))
  if (!identical(tex_title(main), tex_title(other))) e <- c(e, sprintf("%s and main.tex have different titles", name))
  e
}

load_ctx <- function(R) {
  paper <- file.path(R$pca24, "paper")
  ol <- readLines(file.path(paper, "outline.md"), warn = FALSE, encoding = "UTF-8")
  fp <- read.delim(file.path(paper, "claims_fp.tsv"), colClasses = "character")
  vals <- read.delim(file.path(paper, "numbers_values.tsv"), colClasses = "character", quote = "")
  list(ids = outline_ids(ol), fp = setNames(fp$fingerprint, fp$claim),
       key_claims = setNames(lapply(vals$claims, split_claims), vals$key), root = R$pca24)
}

run_paper_checks <- function(R, final = FALSE) {
  paper <- file.path(R$pca24, "paper"); E <- list(); notes <- character()
  g <- read_glossary(readLines(file.path(paper, "glossary.md"), encoding = "UTF-8", warn = FALSE))
  E$glossary <- check_glossary(g)
  gl <- glossary_lists(g); texs <- tex_files(paper)
  readmes <- c(file.path(R$pca24, "README.md"), file.path(dirname(R$pca24), "README.md"),   # the English READMEs, read by more people than the paper,
               file.path(paper, "README_supplement.md"))                                    # and the README of the supplementary material
  E$wording <- c(unlist(lapply(c(file.path(paper, c("outline.md", "revisions.md")), texs), check_file, gl = gl)),
                 unlist(lapply(readmes[file.exists(readmes)], check_file, gl = gl, lang = "en")))
  st <- check_all(R); E$tables <- unlist(lapply(names(st), function(s) if (st[[s]]$status %in% c("STALE", "NO STAMP"))
    sprintf("step %s is %s: %s", s, st[[s]]$status, paste(st[[s]]$reasons, collapse = "; "))))
  o <- capture.output(rc <- run_make(R, check = TRUE)); E$numbers <- if (rc != 0) o[nzchar(o)] else character()
  ctx <- load_ctx(R); allowed <- read_allowed(file.path(paper, "allowed_numbers.tsv")); stated <- character()
  for (f in texs) { ctx$methods <- basename(f) == "sec_methods.tex"
    r <- check_tex(readLines(f, warn = FALSE, encoding = "UTF-8"), basename(f), ctx, allowed)
    E$latex <- c(E$latex, r$errors); stated <- c(stated, r$stated) }
  missing <- setdiff(ctx$ids, stated)
  if (length(missing)) { m <- sprintf("claims no paragraph states yet: %s", paste(missing, collapse = ", ")); if (final) E$coverage <- m else notes <- c(notes, m) }
  paras <- unlist(lapply(tex_files_in_order(paper), function(f) tex_paragraphs(readLines(f, warn = FALSE, encoding = "UTF-8"), basename(f))), recursive = FALSE)
  pr <- check_plan(paras, read_plan(readLines(file.path(paper, "outline.md"), warn = FALSE, encoding = "UTF-8")))
  E$plan <- pr$errors
  an <- file.path(paper, "main_tmlr.tex"); ne <- file.path(paper, "main_neuro.tex"); mm <- readLines(file.path(paper, "main.tex"), warn = FALSE)
  E$mains <- c(check_mains(mm, if (file.exists(an)) readLines(an, warn = FALSE)),
               check_mains(mm, if (file.exists(ne)) readLines(ne, warn = FALSE), "main_neuro.tex", anon = FALSE))
  if (length(pr$unwritten)) { m <- sprintf("paragraphs of the plan not written yet: %s", paste(pr$unwritten, collapse = ", ")); if (final) E$plan <- c(E$plan, m) else notes <- c(notes, m) }
  list(errors = E, notes = notes, n_tex = length(texs))
}

report_paper <- function(res) {
  n <- 0
  for (s in names(res$errors)) for (e in res$errors[[s]]) { cat(sprintf("ERROR [%s] %s\n", s, e)); n <- n + 1 }
  for (x in res$notes) cat(sprintf("NOTE %s\n", x))
  cat(sprintf("\n%s: %d error(s), %d note(s), %d LaTeX file(s)\n", if (n) "CHECK FAILED" else "checks passed", n, length(res$notes), res$n_tex))
  invisible(n)
}

# --------------------------------------------------------------- selftest --
selftest_paper <- function() {
  root <- tempfile("pp"); dir.create(file.path(root, "R"), recursive = TRUE)
  writeLines(c("f <- function(x) {", "  x + 1", "}", "g <- function(y) y"), file.path(root, "R", "a.R"))
  writeLines(c("import os", "", "def h(a):", "    return a", "", "", "def k():", "    pass"), file.path(root, "R", "b.py"))
  mf <- fun_md5(file.path(root, "R", "a.R"), "f"); mh <- fun_md5(file.path(root, "R", "b.py"), "h")
  ctx <- list(ids = c("C1", "C6", "C7", "M5"), fp = c(C6 = "aaaa1111", C7 = "bbbb2222"),
              key_claims = list(cyc.auc.gpt2 = "C6", set.max = "C7"), root = root)
  allowed <- data.frame(pattern = c("\\[[0-9](,[0-9])*\\]", "\\b(24|48)\\b"), reason = c("component", "structure"))
  chk <- function(l, methods = FALSE) { ctx$methods <- methods; check_tex(l, "t.tex", ctx, allowed)$errors }
  has <- function(e, pat) any(grepl(pat, e))
  ok <- c(
    good = !length(chk(c("% claim: C6 @aaaa1111", "The AUC was \\V{cyc.auc.gpt2} over the 24 arrangements in [2,1,1].", "",
                         "\\section{Results}", "", "% claim: C1", "A definition with $\\ell = 2 x - 1$ only."))),
    no_tag = has(chk("Some prose without a tag."), "paragraph without % claim"),
    dash_tag = !length(chk(c("% claim: -", "A transition."))),
    structure_only = !length(chk(c("\\section{Methods}", "\\label{sec:m}"))),
    unknown_claim = has(chk(c("% claim: C99", "Text.")), "C99 is not in"),
    fp_missing = has(chk(c("% claim: C6", "AUC \\V{cyc.auc.gpt2}.")), "has no fingerprint"),
    fp_stale = has(chk(c("% claim: C6 @aaaa0000", "AUC \\V{cyc.auc.gpt2}.")), "written against other values"),
    fp_on_numberless = has(chk(c("% claim: C1 @aaaa1111", "Text.")), "quotes no numbers"),
    two_claims = !length(chk(c("% claim: C6 @aaaa1111, C7 @bbbb2222", "AUC \\V{cyc.auc.gpt2}, spread \\V{set.max}."))),
    key_other_claim = has(chk(c("% claim: C6 @aaaa1111", "Spread \\V{set.max}.")), "set.max\\} belongs to C7"),
    undefined_key = has(chk(c("% claim: C6 @aaaa1111", "AUC \\V{nokey}.")), "nokey\\} is not defined"),
    bare_decimal = has(chk(c("% claim: C6 @aaaa1111", "The AUC was 0.746.")), "bare number\\(s\\) 0.746"),
    bare_in_math_decimal = has(chk(c("% claim: -", "where $x = 0.5$ holds.")), "bare number\\(s\\) 0.5"),
    math_integer_ok = !length(chk(c("% claim: -", "with $r = 2\\,\\mathrm{AUC} - 1$ and", "\\begin{equation}", "m^a = (\\Delta_1 + \\Delta_2)/4", "\\end{equation}"))),
    comment_number_ok = !length(chk(c("% claim: -", "% draft 2", "Text. % 0.746 was the old value"))),
    ref_ok = !length(chk(c("% claim: -", "See Section~\\ref{sec:3} and Fig.~\\ref{fig:2}."))),
    methods_no_src = has(chk(c("% claim: M5", "We used LDA."), methods = TRUE), "without % src:"),
    methods_src_ok = !length(chk(c("% claim: M5", sprintf("%% src: R/a.R f @%s", mf), sprintf("%% src: R/b.py h @%s", mh), "We used LDA."), methods = TRUE)),
    methods_src_dash = !length(chk(c("% claim: M5", "% src: -", "A definition."), methods = TRUE)),
    src_no_checksum = has(chk(c("% claim: M5", "% src: R/a.R f", "We used LDA."), methods = TRUE), "has no checksum"),
    src_changed = has(chk(c("% claim: M5", "% src: R/a.R f @00000000", "We used LDA."), methods = TRUE), "changed since"),
    src_no_function = has(chk(c("% claim: M5", "% src: R/a.R nofun @00000000", "We used LDA."), methods = TRUE), "function nofun not found"),
    src_no_file = has(chk(c("% claim: M5", "% src: R/zz.R f @00000000", "We used LDA."), methods = TRUE), "not found"),
    stated = identical(check_tex(c("% claim: C6 @aaaa1111, C7 @bbbb2222", "Text."), "t.tex", ctx, allowed)$stated, c("C6", "C7")))
  # the checksum follows the function's text, not the rest of the file
  writeLines(c("f <- function(x) {", "  x + 1", "}", "g <- function(y) y * 2"), file.path(root, "R", "a.R"))
  ok["checksum_other_function_edit"] <- identical(fun_md5(file.path(root, "R", "a.R"), "f"), mf)
  writeLines(c("f <- function(x) {", "  x + 2", "}"), file.path(root, "R", "a.R"))
  ok["checksum_own_edit"] <- !identical(fun_md5(file.path(root, "R", "a.R"), "f"), mf)
  ok["python_function"] <- identical(fun_text(file.path(root, "R", "b.py"), "h"), c("def h(a):", "    return a"))
  # paragraph plan
  plan <- read_plan(c("## \u6bb5\u843d\u306e\u8a2d\u8a08", "", "| a | b | c | d |", "| --- | --- | --- | --- |",
                      "| p.one | M1 | x | written text; $x_\\pi$ |", "| p.two | M1, M2 | x | leading space\uff1bsetting 1 |", "| p.three | - | x | |"))
  P <- function(...) tex_paragraphs(c(...), "t.tex")
  cp <- function(...) check_plan(unlist(list(...), recursive = FALSE), plan)$errors
  one <- P("% para: p.one", "% claim: M1", "The written text gives $x_\\pi$.")
  two <- P("% para: p.two", "% claim: M1, M2", "Setting 1 adds a leading space.")
  ok["plan_read"] <- identical(plan$id, c("p.one", "p.two", "p.three")) && identical(plan$terms[[2]], c("leading space", "setting 1")) && !length(plan$terms[[3]])
  ok["plan_good"] <- !length(cp(one, two))
  ok["plan_early_word"] <- has(cp(P("% para: p.one", "% claim: M1", "The written text gives $x_\\pi$ with a leading space."), two), "uses 'leading space'.*later paragraph p.two")
  ok["plan_early_symbol"] <- has(cp(P("% para: p.one", "% claim: M1", "The written text gives $x_\\pi$ and setting 1."), two), "uses 'setting 1'")
  ok["plan_word_missing"] <- has(cp(P("% para: p.one", "% claim: M1", "The written text only."), two), "should first use '\\$x_\\\\pi\\$'")
  ok["plan_order"] <- has(cp(two, one), "comes after p.two in the text but before it in the plan")
  ok["plan_claims"] <- has(cp(P("% para: p.one", "% claim: M2", "The written text gives $x_\\pi$."), two), "claims \\(M2\\) differ from the plan \\(M1\\)")
  ok["plan_no_tag"] <- has(cp(P("% claim: M1", "Prose without a para tag.")), "without % para:")
  ok["plan_unknown"] <- has(cp(P("% para: p.zz", "% claim: M1", "Text.")), "p.zz is not in the paragraph plan")
  ok["plan_unwritten"] <- identical(check_plan(unlist(list(one), recursive = FALSE), plan)$unwritten, c("p.two", "p.three"))
  # the two main files
  mA <- c("\\title{T}", "\\input{sec_a}", "\\input{sec_backmatter}", "\\input{sec_appendix}")
  ok["mains_good"] <- !length(check_mains(mA, c("% x", "\\title{T}", "\\input{sec_a}", "\\input{sec_backmatter_anon}", "\\input{sec_appendix}")))
  ok["mains_missing_section"] <- has(check_mains(mA, c("\\title{T}", "\\input{sec_backmatter_anon}", "\\input{sec_appendix}")), "main_tmlr.tex reads")
  ok["mains_named_backmatter"] <- has(check_mains(mA, c("\\title{T}", "\\input{sec_a}", "\\input{sec_backmatter}", "\\input{sec_appendix}")), "main_tmlr.tex reads")
  ok["mains_commented_input"] <- has(check_mains(mA, c("\\title{T}", "% \\input{sec_a}", "\\input{sec_backmatter_anon}", "\\input{sec_appendix}")), "main_tmlr.tex reads")
  ok["mains_title"] <- has(check_mains(mA, c("\\title{U}", "\\input{sec_a}", "\\input{sec_backmatter_anon}", "\\input{sec_appendix}")), "different titles")
  ok["mains_absent"] <- !length(check_mains(mA, NULL))
  cn <- function(x) check_mains(mA, x, "main_neuro.tex", anon = FALSE)
  ok["mains_neuro_good"] <- !length(cn(c("\\documentclass{elsarticle}", "\\title{T}", "\\input{sec_a}", "\\input{sec_backmatter}", "\\input{sec_appendix}")))
  ok["mains_neuro_anon_backmatter"] <- has(cn(c("\\title{T}", "\\input{sec_a}", "\\input{sec_backmatter_anon}", "\\input{sec_appendix}")), "main_neuro.tex reads")
  ok["mains_neuro_missing_section"] <- has(cn(c("\\title{T}", "\\input{sec_backmatter}", "\\input{sec_appendix}")), "main_neuro.tex reads")
  ok["mains_neuro_order"] <- has(cn(c("\\title{T}", "\\input{sec_backmatter}", "\\input{sec_a}", "\\input{sec_appendix}")), "main_neuro.tex reads")
  ok["mains_neuro_title"] <- has(cn(c("\\title{U}", "\\input{sec_a}", "\\input{sec_backmatter}", "\\input{sec_appendix}")), "main_neuro.tex and main.tex have different titles")
  # the introduction may use a later paragraph's word, but not out of plan order or without its own words
  ok["plan_intro_preview"] <- !length(cp(tex_paragraphs(c("% para: p.one", "% claim: M1", "The written text gives $x_\\pi$ with a leading space."), "sec_intro.tex"), two))
  ok["plan_intro_own_word"] <- has(cp(tex_paragraphs(c("% para: p.one", "% claim: M1", "The written text only."), "sec_intro.tex"), two), "should first use")
  ok["plan_heading_ignored"] <- !length(cp(P("\\subsection{With a leading space}"), one, two))
  plan2 <- read_plan(c("## \u6bb5\u843d\u306e\u8a2d\u8a08", "", "| a | b | c | d |", "| --- | --- | --- | --- |",
                       "| q.one | - | x | `principal component analysis` |", "| q.two | - | x | `principal component` |"))
  cp2 <- function(...) check_plan(unlist(list(...), recursive = FALSE), plan2)$errors
  q2 <- P("% para: q.two", "% claim: -", "Each principal component has loadings.")
  ok["plan_longer_word"] <- !length(cp2(P("% para: q.one", "% claim: -", "We ran principal component analysis."), q2))
  ok["plan_shorter_word_early"] <- has(cp2(P("% para: q.one", "% claim: -", "We ran principal component analysis on the principal components."), q2), "uses 'principal component'.*later paragraph q.two")
  unlink(root, recursive = TRUE)
  print(ok); if (!all(ok)) quit(status = 1); cat("selftest OK\n")
}

main_paper <- function() {
  a <- commandArgs(trailingOnly = TRUE)
  Sys.setlocale("LC_CTYPE", "C.UTF-8")
  if ("--selftest" %in% a) return(selftest_paper())
  R <- fresh_root(dirname(PAPER_DIR))
  n <- report_paper(run_paper_checks(R, final = "--final" %in% a))
  if (n > 0) quit(status = 1)
}

if (sys.nframe() == 0) main_paper()
