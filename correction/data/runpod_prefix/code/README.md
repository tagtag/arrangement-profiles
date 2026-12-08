# The code that computed `../results_delta/` and `../results_sigma/` (RunPod, 4 x A100)

This directory keeps the files of the bundle `runpod_prefix.tgz`
(md5 459f10d33c0f54187d4b81237e53af25, the version the sending script checked) that are not
elsewhere in the repository: `rented_run_prefix_all.sh` (the run), `start_all.sh`,
`status_all.sh`, `MD5SUMS.txt` (every file of the bundle) and `SOURCE.txt`.

`rented_run_prefix_all.sh` sets `SIGMA_PREFIX_SPACE=1` (a leading space) and runs
- phase A: `block_order_pll.py --kind causal --device cuda --dtype float32 --max-perms 24`
  (setting 1) for gpt2, gpt2-medium, gpt2-large, gpt2-xl and Qwen3-4B-Base -> `../results_delta/`;
- phase B: `block_sigma_fb.py --device cuda --dtype bfloat16 --max-perms 24` for LLaDA-8B-Base
  (mask token 126336) on the seven corpora, one shard per GPU -> `../results_sigma/`.

Every Python file and every `fixed_text_*.json` of the bundle is identical to the file of the
same name in `order-intervention/`. The two corpora of Ref. [taguchi2026]
(`fixed_text_graphcorpus*.json`) were copied in on the pod from another bundle; they are
`correction/data/inputs/`. To check the bundle against its list:

    cd correction/data/runpod_prefix
    awk '{f=$2; p=(system("test -f code/" f)==0) ? "code/" f : "../../../order-intervention/" f; print $1 "  " p}' \
        code/MD5SUMS.txt | md5sum -c
