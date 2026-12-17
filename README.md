# What the block-level entropy production of language models leaves out

Code and computed values for the paper *What the block-level entropy production
of language models leaves out: the reversal-symmetric part of arrangement
profiles*, by Y.-H. Taguchi and Turki Turki, arXiv:2612.26012
(https://arxiv.org/abs/2612.26012).

Releases are archived on Zenodo under the DOI
https://doi.org/10.5281/zenodo.25272552, which covers all released versions.

## What the paper does

- Ref. [1] defines the
  block-level entropy production of a language model, which reverses the order
  of the sentences of a text. The quantity tends to be larger for causal texts
  than for non-causal texts.
- A language model gives a log-probability to each of the 24 arrangements of
  the four sentences A, B, C and D of a written text; a masked language model
  gives one for left-to-right unmasking and one for right-to-left unmasking.
  The paper treats the log-probabilities per token of the 24 arrangements as
  one arrangement profile.
- The exchange of the unmasking order and the reversal of the arrangement
  split the profiles into four parts. Every quantity made from the block-level
  entropy production uses only the reversal-antisymmetric parts; the
  reversal-symmetric parts correspond to the frenesy of stochastic
  thermodynamics.
- In the reversal-antisymmetric parts, the cyclic contrast carries most of the
  separation of causal texts from non-causal texts. The reversal-symmetric
  parts separate them nearly as well, also across corpus groups, through the
  adjacency of consecutive sentences and the splitting of sentences B, C and D
  by sentence A.
- Word overlap between sentences, a control without a language model, does not
  explain the adjacency of consecutive sentences, but it alone separates the
  causal and the non-causal texts of the ChatGPT corpus almost perfectly.

## Reproducing every number

Every number in the text of the paper is a macro, `\V{name}`, defined in
`pca24/paper/numbers_spec.tsv` by the output table, the row and the column it
is read from, and the claims of the paper that use it. The output tables are
made from stored values by R scripts, one analysis step each, listed in
`pca24/paper/steps.tsv`. No step needs a GPU.

```
cd pca24
Rscript paper/run_step.R all     # every analysis step; writes out/ and the record out/STAMPS/<step>.tsv
Rscript paper/check_fresh.R      # every output table against the record of the run that made it
Rscript paper/make_numbers.R     # every number of the paper, from the output tables -> paper/numbers.tex
Rscript paper/check_paper.R      # the checks of the paper sources
Rscript paper/build.R            # numbers, checks and, where latexmk is installed, paper/build/main.pdf, main_tmlr.pdf and main_neuro.pdf
```

The scripts need R (version 4.2.0 was used) and the R package `jsonlite`.
`Rscript paper/compare_tables.R FILE.tsv ...` compares a rebuilt table with the
committed one. The self-tests of the scripts run with

```
cd pca24
for f in R/*.R paper/*.R; do grep -q -- --selftest "$f" && Rscript "$f" --selftest; done
```

`pca24/README.md` describes the inputs, the steps, the checks and the output
files.

## The GPU computations

Three sets of values were recomputed on GPUs (RunPod) for this paper, each
with a short patch to a script of the repository of Ref. [2], and are stored
here:

- `pca24/delta1/`: Δ_block of the five autoregressive models in setting 1,
  with the values of all 24 arrangements
  (`pca24/blkord_perms.patch` on `order-intervention/block_order_pll.py`).
- `pca24/arlogp_run/`: the log-probabilities of the 24 arrangements of the
  same models and setting (`pca24/arlogp/blkord_logp.patch`, on top of the
  first patch).
- `pca24/sigblk_run/`: the token log-probabilities of the three masked
  language models for the 24 arrangements (`pca24/sigblk/sigfb_tokens.patch`,
  option `--save-tokens` of `order-intervention/block_sigma_fb.py`).

The other values of the masked language models and the values of settings 2A
and 2B are the stored values of Ref. [2] in `correction/data/`
(`pca24/sources.tsv`).

## Layout

```
pca24/
  README.md              inputs, steps, checks and output files
  sources.tsv            the stored values that the analysis reads
  blkord_perms.patch     saves the values of all 24 arrangements
  R/                     one R script per analysis step
  out/                   the output tables and the records of the runs
  delta1/                values recomputed on GPUs (see above)
  arlogp_run/            values recomputed on GPUs (see above)
  sigblk_run/            values recomputed on GPUs (see above)
  runpod/                runs that made delta1/
  arlogp/                runs that made arlogp_run/
  sigblk/                runs that made sigblk_run/
  paper/                 the LaTeX sources and the checks of the paper
```

In `pca24/paper/`, `main.tex` is the version of the paper with the names of
the authors and `main_tmlr.tex` the anonymous version for double-blind review.
Both read the same `sec_*.tex`, except that `main_tmlr.tex` reads
`sec_backmatter_anon.tex` in place of `sec_backmatter.tex`.
`main_neuro.tex` is the version for the submission to Neurocomputing, in the
Elsevier class `elsarticle` (`elsarticle.cls` and `elsarticle-harv.bst`, not
modified); it reads the same `sec_*.tex` as `main.tex`.
`outline.md` (claims and their evidence), `glossary.md` (the terms of the
paper) and `revisions.md` (corrections of quoted numbers) are the authors'
working files, in Japanese; `check_paper.R` reads them. `sync_overleaf.sh`
is a helper with which the authors send the LaTeX files to their Overleaf
project. `make_supplement.sh` makes the anonymous supplementary material for
the review from the last commit, with `README_supplement.md` as its README.

## The rest of this repository

`correction/`, `order-intervention/`, `paper/`, `paper_v2/`, `paper_v4/` and
`bert-affinity/` come from the repository of Ref. [2]
(https://github.com/tagtag/sigma-order). They are here because the corpora and
the stored values that this paper reads are in `correction/data/` and
`order-intervention/`. The description of that repository is in
`README_sigma-order.md`; its code and data are archived on Zenodo
(https://doi.org/10.5281/zenodo.24975472).

## References

1. T. Sagawa, Stochastic thermodynamics for autoregressive generative models:
   a non-Markovian perspective, PRX Intelligence 1, 023013 (2026).
2. Y.-H. Taguchi, The block-level entropy production of language models:
   tokenization dependence and a comparison with masked diffusion models,
   arXiv:2611.23049, version 4 (2026).

## Licence

MIT (see `LICENSE`).
