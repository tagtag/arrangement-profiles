# =============================================================================
# fresh_lib.R -- shared by run_step.R and check_fresh.R (no main)
#
# A step of paper/steps.tsv is fresh when nothing it depends on has changed
# since it was last run through run_step.R:
#   - the script and every script it sources (followed recursively)
#   - every input file (and no input file appeared or disappeared)
#   - every output file (an output written by a run outside run_step.R, or
#     edited by hand, no longer has the recorded md5)
#   - every upstream step (column 'after') is itself fresh
# The record of a run is out/STAMPS/<step>.tsv: one line per file
# (kind, path relative to the repository, md5) and '#' lines with the date,
# host, git commit, R version and command.
# =============================================================================

fresh_root <- function(pca24) { p <- normalizePath(pca24); list(pca24 = p, repo = dirname(p)) }
stamp_dir <- function(R) file.path(R$pca24, "out", "STAMPS")

read_steps <- function(R, f = file.path(R$pca24, "paper", "steps.tsv")) {
  s <- read.delim(f, comment.char = "#", stringsAsFactors = FALSE, colClasses = "character", na.strings = character())
  s[] <- lapply(s, trimws); s
}
split_list <- function(x) { v <- trimws(strsplit(x, ";", fixed = TRUE)[[1]]); v[nzchar(v) & v != "-"] }
rel_to_repo <- function(R, f) { f <- normalizePath(f, mustWork = FALSE); sub(paste0("^", gsub("([.\\\\+*?^$(){}|\\[\\]])", "\\\\\\1", R$repo), "/"), "", f) }

files_below <- function(d) list.files(d, recursive = TRUE, full.names = TRUE, all.files = FALSE)

sources_rows <- function(R) {
  s <- read.delim(file.path(R$pca24, "sources.tsv"), comment.char = "#", stringsAsFactors = FALSE, colClasses = "character")
  s$name <- trimws(s$name); s
}
SAGAWA_CORPORA <- c("Opus46", "Fable5", "GPT54", "GPT56", "Gemini31")
meta_files <- function(R) c(file.path(R$repo, "correction", "data", "inputs",
                                      c("graphcorpus_index.json", "corpus_accepted.jsonl", "graphcorpus_gpt_index.json", "corpus_accepted_gpt.jsonl")),
                            file.path(R$repo, "order-intervention", paste0("fixed_text_", SAGAWA_CORPORA, ".json")))

# expand one inputs/outputs cell to absolute file paths; 'declared' keeps the items that matched nothing
expand_items <- function(R, cell, exclude_stamps = TRUE) {
  out <- character(); none <- character()
  for (it in split_list(cell)) {
    rows <- function() sources_rows(R)$name
    f <- if (it == "@meta") meta_files(R)
         else if (it == "@pca_rows") unlist(lapply(file.path(R$pca24, "out", rows()), function(d) if (dir.exists(d)) files_below(d)))
         else if (it == "@pca_vectors") file.path(R$pca24, "out", rows(), "vectors.tsv.gz")
         else if (startsWith(it, "@sources:")) { s <- sources_rows(R); pat <- glob2rx(sub("^@sources:", "", it))
           unlist(lapply(s$globs[grepl(pat, s$name)], function(g) unlist(lapply(file.path(R$repo, split_list(g)), Sys.glob)))) }
         else if (endsWith(it, "/")) unlist(lapply(Sys.glob(file.path(R$pca24, sub("/$", "", it))), files_below))
         else Sys.glob(file.path(R$pca24, it))
    f <- as.character(unlist(f)); f <- f[file.exists(f) & !dir.exists(f)]
    if (!length(f)) none <- c(none, it)
    out <- c(out, f)
  }
  out <- unique(normalizePath(out))
  if (exclude_stamps) out <- out[!grepl("/out/STAMPS/", out, fixed = TRUE)]
  list(files = sort(out, method = "radix"), none = none)
}

# the script and the scripts it sources through source(file.path(PCA24_R_DIR, "x.R")), recursively
script_chain <- function(R, script) {
  todo <- normalizePath(file.path(R$pca24, script)); seen <- character()
  while (length(todo)) {
    f <- todo[1]; todo <- todo[-1]; if (f %in% seen) next
    seen <- c(seen, f)
    if (!file.exists(f)) next
    l <- readLines(f, warn = FALSE)
    m <- regmatches(l, regexpr('source\\(file\\.path\\(PCA24_R_DIR, *"[^"]+"\\)\\)', l))
    todo <- c(todo, file.path(dirname(f), sub('.*"([^"]+)".*', "\\1", m)))
  }
  seen
}

# md5 of the content: a .gz file is compared by its decompressed bytes, so a gzip header
# (time stamp) cannot make a rewritten but identical table look changed
md5_of <- function(f) {
  if (!length(f)) return(character())
  vapply(f, function(x) {
    if (!endsWith(x, ".gz")) return(unname(tools::md5sum(x)))
    tmp <- tempfile(); on.exit(unlink(tmp))
    con <- gzfile(x, "rb"); bytes <- list(); repeat { b <- readBin(con, "raw", 1e7); if (!length(b)) break; bytes[[length(bytes) + 1]] <- b }; close(con)
    writeBin(do.call(c, bytes), tmp); paste0("gz:", unname(tools::md5sum(tmp)))
  }, "", USE.NAMES = FALSE)
}

git_commit <- function(R) { x <- tryCatch(suppressWarnings(system2("git", c("-C", R$pca24, "rev-parse", "--short", "HEAD"), stdout = TRUE, stderr = FALSE)), error = function(e) character())
  if (length(x)) x[1] else "-" }

write_stamp <- function(R, step, command) {
  sc <- script_chain(R, step$script); inp <- expand_items(R, step$inputs); outp <- expand_items(R, step$outputs)
  if (!length(outp$files)) stop("step ", step$step, ": no output files after the run (", step$outputs, ")")
  d <- rbind(data.frame(kind = "script", path = sc, stringsAsFactors = FALSE),
             data.frame(kind = rep("input", length(inp$files)), path = inp$files, stringsAsFactors = FALSE),
             data.frame(kind = rep("output", length(outp$files)), path = outp$files, stringsAsFactors = FALSE))
  d$md5 <- ifelse(file.exists(d$path), md5_of(d$path), "-")
  d$path <- rel_to_repo(R, d$path)
  dir.create(stamp_dir(R), recursive = TRUE, showWarnings = FALSE)
  f <- file.path(stamp_dir(R), paste0(step$step, ".tsv"))
  head <- c(sprintf("#step\t%s", step$step), sprintf("#date\t%s", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")),
            sprintf("#host\t%s", Sys.info()[["nodename"]]), sprintf("#commit\t%s", git_commit(R)),
            sprintf("#R\t%s", R.version.string), sprintf("#command\t%s", command),
            if (length(inp$none)) sprintf("#no_input_matched\t%s", paste(inp$none, collapse = ";")))
  writeLines(c(head, "kind\tpath\tmd5", paste(d$kind, d$path, d$md5, sep = "\t")), f)
  invisible(f)
}

read_stamp <- function(R, name) {
  f <- file.path(stamp_dir(R), paste0(name, ".tsv")); if (!file.exists(f)) return(NULL)
  l <- readLines(f, warn = FALSE); h <- l[startsWith(l, "#")]
  meta <- setNames(sub("^[^\t]*\t", "", h), sub("^#", "", sub("\t.*$", "", h)))
  d <- read.delim(textConnection(l[!startsWith(l, "#")]), stringsAsFactors = FALSE, colClasses = "character")
  list(meta = meta, files = d)
}

# status of one step (ignoring upstream): list(status, reasons)
#   FRESH; STALE (reasons); NO STAMP; UNCHECKED (inputs or outputs recorded but not on this machine)
check_step_own <- function(R, step) {
  st <- read_stamp(R, step$step)
  if (is.null(st)) return(list(status = "NO STAMP", reasons = "never run through run_step.R"))
  why <- character(); absent <- character()
  rec <- st$files; abs <- file.path(R$repo, rec$path)
  now <- c(script = list(script_chain(R, step$script)), input = list(expand_items(R, step$inputs)$files))
  for (k in c("script", "input")) {
    r <- rec[rec$kind == k, ]; cur <- rel_to_repo(R, now[[k]])
    for (p in setdiff(cur, r$path)) why <- c(why, sprintf("%s added since the run: %s", k, p))
    for (i in seq_len(nrow(r))) { a <- file.path(R$repo, r$path[i])
      if (!file.exists(a)) { absent <- c(absent, r$path[i]); next }
      if (md5_of(a) != r$md5[i]) why <- c(why, sprintf("%s changed since the run: %s", k, r$path[i])) }
  }
  r <- rec[rec$kind == "output", ]
  for (i in seq_len(nrow(r))) { a <- file.path(R$repo, r$path[i])
    if (!file.exists(a)) { absent <- c(absent, r$path[i]); next }
    if (md5_of(a) != r$md5[i]) why <- c(why, sprintf("output differs from the run (rerun outside run_step.R, or edited): %s", r$path[i])) }
  curout <- rel_to_repo(R, expand_items(R, step$outputs)$files)
  for (p in setdiff(curout, r$path)) why <- c(why, sprintf("output not written by the recorded run: %s", p))
  if (length(why)) return(list(status = "STALE", reasons = why))
  if (length(absent)) return(list(status = "UNCHECKED", reasons = sprintf("%d recorded file(s) not on this machine, e.g. %s", length(absent), absent[1])))
  list(status = "FRESH", reasons = character())
}

# no file may be an output of two steps: the second run would make the first step's record wrong
# (out/sigma_*/ once matched out/sigma_direction/ as well as the PCA rows)
check_outputs_disjoint <- function(R, steps) {
  owner <- list()
  for (i in seq_len(nrow(steps))) for (f in rel_to_repo(R, expand_items(R, steps$outputs[i])$files))
    owner[[f]] <- c(owner[[f]], steps$step[i])
  both <- Filter(function(x) length(x) > 1, owner)
  if (length(both)) stop("files that are outputs of two steps (fix paper/steps.tsv):\n",
                         paste0("  ", names(both), ": ", vapply(both, paste, "", collapse = ", "), collapse = "\n"))
}

# all steps, with upstream propagation (a step after a non-fresh step is STALE)
check_all <- function(R, steps = read_steps(R)) {
  check_outputs_disjoint(R, steps)
  res <- list()
  for (i in seq_len(nrow(steps))) {
    s <- steps[i, ]; r <- check_step_own(R, s)
    for (u in split_list(s$after)) {
      if (is.null(res[[u]])) stop("step ", s$step, ": upstream step ", u, " is not listed before it in steps.tsv")
      # an upstream rerun that changed the files this step reads shows up as a changed input;
      # here only an upstream step that is itself not fresh makes this one stale
      if (res[[u]]$status %in% c("STALE", "NO STAMP")) {
        r$status <- if (r$status == "NO STAMP") "NO STAMP" else "STALE"
        r$reasons <- c(r$reasons, sprintf("upstream step %s is %s", u, res[[u]]$status)) }
    }
    res[[s$step]] <- r
  }
  res
}

git_uncommitted <- function(R) {
  x <- tryCatch(suppressWarnings(system2("git", c("-C", R$pca24, "status", "--porcelain", "--", "out", "paper"), stdout = TRUE, stderr = FALSE)),
                error = function(e) character())
  x[nzchar(x)]
}
