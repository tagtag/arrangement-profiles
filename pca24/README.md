# pca24: arrangement profiles of language models

This folder holds the analysis of the paper *What the block-level entropy
production of language models leaves out: the reversal-symmetric part of
arrangement profiles*. The README at the top of the repository says what the
paper does and how to reproduce every number. This file describes the inputs,
the steps, the recomputations on GPUs, the checks and the output files. Every
command runs in `pca24/`.

## Inputs

The written texts are the 1847 written texts of Ref. [2]: the corpora of
Ref. [1] (five corpora of 200 written texts each), the Claude–Gemini corpus
(688) and the ChatGPT corpus (159). Each has four sentences, A, B, C and D.

`sources.tsv` lists the stored values that the analysis reads, one row per
quantity, model and setting:

| rows | quantity | models | setting | stored values |
|---|---|---|---|---|
| `sigma_*` | σ | LLaDA-8B-Base, iLLaDA-8B-Base, bert-base-uncased | 1 (bert-base-uncased: WordPiece) | `correction/data/runpod_prefix/`, `correction/data/runpod_illada/`, `correction/data/bert_sigfb/`, `order-intervention/results_sigfb/` |
| `delta_l2r_*` | Δ_l2r, the Δ_block of a masked language model | the same three | the same | the same files |
| `delta1_*` | Δ_block | gpt2, gpt2-medium, gpt2-large, gpt2-xl, Qwen3-4B-Base | 1 | `pca24/delta1/results/` (recomputed, below) |
| `delta2A_*` | Δ_block | the same five | 2A | `correction/data/runpod_ab/results_delta_2a/` |
| `delta2B_*` | Δ_block | the same five | 2B | `correction/data/runpod_ab/results_delta_2b/` |

The files of σ also hold the log-probabilities of both unmasking orders, from
which the steps compute ℓ_l2r, ℓ_r2l and m. Settings 2A and 2B cover the
Claude–Gemini corpus and the ChatGPT corpus (all seven corpora for
Qwen3-4B-Base in setting 2B). Three steps also read the values recomputed for
this paper, `arlogp_run/` and `sigblk_run/` (below), and some steps read the
corpus files in `correction/data/inputs/` and `order-intervention/`.

## Steps

`paper/steps.tsv` lists the analysis steps in the order in which they run.
Each step is run through `Rscript paper/run_step.R <step>`, which records the
md5 of the script (and of the scripts that it sources), of the inputs and of
the outputs in `out/STAMPS/<step>.tsv`.

| step | script | what it computes | paper |
|---|---|---|---|
| `pca` | `R/pca24_run.R` | the principal component analysis of every row of `sources.tsv`, in `out/<row>/` and `out/summary.tsv` | 3.1, 3.3.1 |
| `check_delta1` | `R/pca24_check_delta1.R` | the recomputed values of setting 1 against the stored values of Ref. [2] | 2.2 |
| `cyclic` | `R/pca24_cyclic.R` | the cyclic pattern, the cyclic contrast and its AUC in the three settings | 3.1 |
| `sigma_direction` | `R/pca24_sigma_direction.R` | the isotypic components, the linear discriminant analysis of the parts of σ, the cross-group evaluation and the ends-minus-middle effects | 3.2, 3.4 |
| `sigma_l2r_r2l` | `R/pca24_sigma_l2r_r2l.R` | the ends-minus-middle effect of σ for each unmasking order | 3.4.2 |
| `cyclic_dirs` | `R/pca24_cyclic_dirs.R` | the cyclic contrast of ℓ_l2r, ℓ_r2l, σ and m | 3.3.1 |
| `meanlogp` | `R/pca24_meanlogp.R` | the parts of m, the first-order contrasts and the adjacency effects | 3.3.2, 3.5 |
| `arlogp` | `R/pca24_arlogp.R` | the check of `arlogp_run/` and the same analysis for ℓ of the autoregressive models | 2.2, 3.6 |
| `sigblk_check` | `R/pca24_sigblk_check.R` | the check of `sigblk_run/` and the per-sentence contributions | 2.2 |
| `sigblk_decomp` | `R/pca24_sigblk_decomp.R` | the ends-minus-middle effect split into per-sentence contributions | 3.4.2 |
| `overlap` | `R/pca24_overlap.R` | the word overlap, the overlap contrast and their comparison with the language models | 3.8 |
| `identities` | `R/pca24_identities.R` | the split into four parts (algebra and stored values), the identity of the consecutive-pair contrast and the single-shuffle weights | 2.3, 2.6, 4 |

Section 3.7 (bert-base-uncased) reads the outputs of several steps.

## Recomputations on GPUs

The three sets of recomputed values were made on RunPod. Each folder below
holds the script that builds the bundle sent to the GPU machine
(`make_bundle.sh`), the script that runs it (`rented_run_*.sh`) and the
instructions (`README_runpod.txt`). Each run checks the md5 of the bundle and
of the patched script before it starts, and stores the md5 of its results.

| values | patch | folder | check |
|---|---|---|---|
| `delta1/`: Δ_block of the five autoregressive models in setting 1, all 24 arrangements | `blkord_perms.patch` on `order-intervention/block_order_pll.py` | `runpod/` | step `check_delta1` |
| `arlogp_run/`: the log-probabilities of the 24 arrangements, the same models and setting | `arlogp/blkord_logp.patch`, on top of the first patch | `arlogp/` | step `arlogp` |
| `sigblk_run/`: the token log-probabilities of the three masked language models | `sigblk/sigfb_tokens.patch` (option `--save-tokens` of `order-intervention/block_sigma_fb.py`) | `sigblk/` | step `sigblk_check` |

`submit_delta1.sh` and `pbs/` run the computation of `delta1/` on the CPUs of
a PBS cluster instead; the stored values come from RunPod.

## Checks

- `Rscript paper/check_fresh.R` compares every step with its record: FRESH, or
  STALE with the reason (the script, an input or an output changed, or an
  upstream step is not fresh), or NO STAMP. `Rscript paper/run_step.R stale`
  runs the steps that are not fresh, in order.
- `Rscript paper/make_numbers.R --check` tells whether `paper/numbers.tex`
  is what the current tables and `paper/numbers_spec.tsv` give.
- `Rscript paper/compare_tables.R FILE.tsv ...` compares a rebuilt table with
  the committed one (SAME, ORDER, DIGITS or CHANGED).
- Every script in `R/` except `pca24_check_delta1.R` has a self-test, and so
  have the tools in `paper/` that check or write files. The README at the top
  of the repository gives the command that runs them all.

The tables are written with ten significant digits, which keeps the last
digits of the matrix computations, which differ between machines, out of the
files.

## The paper

- `paper/numbers_spec.tsv` defines every number of the paper: its name, the
  table, the rows (an R expression), the column, how the rows are combined,
  the format, a condition that the value must satisfy, and the claims that use
  it. `paper/make_numbers.R` writes `paper/numbers.tex` and stops without
  writing if a condition fails or a table is not fresh.
- `paper/check_paper.R` checks the LaTeX sources: the terms of the glossary,
  numbers typed into the text instead of macros (`paper/allowed_numbers.tsv`
  lists the allowed forms), the claim that each paragraph states and the
  numbers it uses, a fingerprint of those numbers recorded in the paragraph,
  the md5 of the code that each paragraph of the Methods describes, and the
  order of the paragraphs and of the terms that they introduce.
- `paper/stamp.R` renews the fingerprint of a paragraph after it has been
  read again and records the change in `paper/revisions.md`.
- `paper/build.R` runs the numbers and the checks, and builds the PDFs of
  `paper/main.tex`, the version with the names of the authors, with the
  commit, the state of the numbers and the result of the checks in its footer,
  of `paper/main_tmlr.tex`, the anonymous version for double-blind review, and
  of `paper/main_neuro.tex`, the version for Neurocomputing.
- `paper/make_supplement.sh` makes the anonymous supplementary material for
  the review from the last commit, and checks it; `paper/README_supplement.md`
  is its README.

## Output files

`out/<row>/` holds the principal component analysis of one row of
`sources.tsv`; `out/<step>/` holds the tables of the other steps, with a
`log.txt` that records the input files and their md5. `out/STAMPS/` holds the
records of the runs.

## References

1. T. Sagawa, PRX Intelligence 1, 023013 (2026).
2. Y.-H. Taguchi, arXiv:2611.23049, version 4 (2026).
