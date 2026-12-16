# Supplementary material: code and computed values

This archive holds the code and the computed values of the submission *What
the block-level entropy production of language models leaves out: the
reversal-symmetric part of arrangement profiles*. It is a copy of the
repository of the paper, which is public with a DOI that is not given here, to
keep the review anonymous. The last section of this file lists what the copy
leaves out or changes so that it does not name the authors.

## Contents

```
README.md             this file
pca24/                the analysis: R scripts, records of the runs, output
                      tables and the values recomputed on GPUs
correction/data/      stored values and corpora of Ref. [2] that the analysis reads
order-intervention/   stored values and corpora of Ref. [2] that the analysis reads
anonymized_logs/      logs of the runs, with the paths of the machine replaced
```

`pca24/README.md` describes the inputs, the steps, the recomputations on GPUs,
the checks and the output files. Where it refers to the README at the top of
the repository, this file takes its place. Of `correction/` and
`order-intervention/`, only the files that the runs read are here. The whole
repository of Ref. [2], with the scripts that the patches in `pca24/` change,
is archived on Zenodo (https://doi.org/10.5281/zenodo.24975472).

## Reproducing every number

Every number in the text of the paper is a macro, `\V{name}`, defined in
`pca24/paper/numbers_spec.tsv` by the output table, the row and the column it
is read from. The output tables are made from the stored values by R scripts,
one analysis step each, listed in `pca24/paper/steps.tsv`. No step needs a GPU.
The scripts need R (version 4.2.0 was used) and the R package `jsonlite`.

```
cd pca24
Rscript paper/check_fresh.R      # every output table against the record of the run that made it
Rscript paper/make_numbers.R     # every number of the paper, from the output tables -> paper/numbers.tex
(cd paper && latexmk -pdf main_tmlr.tex)   # the PDF of the submission
Rscript paper/run_step.R all     # every analysis step again; writes out/ and out/STAMPS/
```

The self-tests of the scripts run with

```
cd pca24
for f in R/*.R paper/*.R; do grep -q -- --selftest "$f" && Rscript "$f" --selftest; done
```

## What the copy leaves out or changes

- The PDF figures that the steps draw under `pca24/out/`. The paper has no
  figures; they are left out to keep this archive under the size limit of the
  supplementary material, and the scripts draw them again.
- The logs under `pca24/out/` that print the paths of the machine on which
  they ran. They are in `anonymized_logs/`, under the same paths, with the top
  of the repository replaced by `<repo>` and the home folder by `~`.
- Because of these two changes, `paper/check_fresh.R` shows the steps that
  wrote these files as UNCHECKED: these files are absent, and the files that
  are here have the md5 of the record. `paper/make_numbers.R` then writes the
  same `paper/numbers.tex` as the one here, except for its status line, which
  says `unchecked here` instead of `fresh`.
- The files that name the authors: the LaTeX source of the version with the
  names (`main.tex`) and its back matter (`sec_backmatter.tex`), the licence
  file and the README at the top of the repository.
- The working files of the authors, which are in Japanese (`outline.md`,
  `outline_values.md`, `glossary.md` and `revisions.md` in `pca24/paper/`),
  and the files that only the checks of the paper sources use
  (`check_paper.R`, `check_terms.R`, `check_glossary.R`, `paper_lib.R`,
  `allowed_numbers.tsv`, `stamp.R` and `build.R`).
- The instructions for the runs on GPUs, which are in Japanese
  (`README_runpod.txt` in `pca24/runpod/`, `pca24/arlogp/` and
  `pca24/sigblk/`); `pca24/README.md` describes the same runs.
- The helper that copies the LaTeX files to the online editor of the authors,
  and the script that makes this archive.
- The comments of the LaTeX sources and of `refs.bib`, which are notes of the
  authors. The `%` signs are kept, so the typesetting does not change.

The code is released under the MIT License; the licence file is left out
because it names the authors.

## References

1. T. Sagawa, Stochastic thermodynamics for autoregressive generative models:
   a non-Markovian perspective, PRX Intelligence 1, 023013 (2026).
2. Y.-H. Taguchi, The block-level entropy production of language models:
   tokenization dependence and a comparison with masked diffusion models,
   arXiv:2611.23049, version 4 (2026).
