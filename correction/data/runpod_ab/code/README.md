# The code that computed settings 2A and 2B (RunPod, 2026-11-27)

`rented_run_delta_ab.sh` ran on RunPod (4 x A100) and wrote `../results_delta_2a/` and
`../results_delta_2b/`. It ran with `SIGMA_PREFIX_SPACE=0` (no leading space),
`--kind causal --device cuda --dtype float32 --max-perms 24`, and `--rearrange blocks`
(setting 2A, procedure 2-T) or `--rearrange text` (setting 2B, procedure 2-S).

`../MD5SUMS_runpod_code.txt` lists the md5 of every file the pod used. This directory keeps
the four files that are not elsewhere in the repository:

| file | md5 | what it is |
| --- | --- | --- |
| block_order_pll.py | 0f50f4e4710773808a14e64eb1635d3e | `order-intervention/block_order_pll.py` (md5 5d2ac533...) with one added line that stores every arrangement's value ("perms") and a two-line comment; the same line as `pca24/blkord_perms.patch` |
| rented_run_delta_ab.sh | 06417f19894f60097395c877457da019 | the run |
| start_ab.sh | 25f61a9e7abda84785bc114d685a8e62 | starts the run in the background |
| status_ab.sh | 260e6d3f54bd9b1c796bd824f0a60df9 | shows the progress |

The other files of the list are identical to the files of the same name in
`order-intervention/` (aoar_core.py, block_order_selftest.py, block_sigma_fb.py,
block_sigma_fb_selftest.py, block_vs_fb_selftest.py, order_intervention.py, pll_sigma.py,
retok_regression.py, fixed_text_*.json). To check everything against the list:

    cd correction/data/runpod_ab
    awk '{f=$2; p=(system("test -f code/" f)==0) ? "code/" f : "../../../order-intervention/" f; print $1 "  " p}' \
        MD5SUMS_runpod_code.txt | md5sum -c
