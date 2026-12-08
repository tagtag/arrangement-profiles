# The code that computed `../results_sigma/` (RunPod, 2 x RTX PRO 4500)

This directory keeps the files of the bundle `runpod_prefix2.tgz`
(md5 084aa02d9f49ea4c6fee2472247b175e) that are not elsewhere in the repository:
`run_illada_prefix.sh` (the run), `rented_run_prefix_all.sh`, `start_all.sh`, `status_all.sh`,
`MD5SUMS.txt` (every file of the bundle, written with the folder name `runpod_all/`) and
`SOURCE.txt`.

`run_illada_prefix.sh` runs `SKIP_A=1 LLADA=GSAI-ML/iLLaDA-8B-Base LLADA_MASK=5 bash start_all.sh`:
`rented_run_prefix_all.sh` skips phase A and runs phase B, `block_sigma_fb.py --device cuda
--dtype bfloat16 --max-perms 24` with a leading space (`SIGMA_PREFIX_SPACE=1`), for
iLLaDA-8B-Base on the seven corpora. This `rented_run_prefix_all.sh` differs from the one in
`correction/data/runpod_prefix/code/` only by `SKIP_A` and by the files it downloads; phase B
is the same.

Every Python file and every `fixed_text_*.json` of the bundle is identical to the file of the
same name in `order-intervention/`. To check the bundle against its list:

    cd correction/data/runpod_illada
    sed 's#  runpod_all/#  #' code/MD5SUMS.txt | \
        awk '{f=$2; p=(system("test -f code/" f)==0) ? "code/" f : "../../../order-intervention/" f; print $1 "  " p}' | md5sum -c
