#!/bin/bash
#=====================================================================
# RunPod runbook: sigma over the 24 arrangements with every token's
# log-probability kept (both assembly directions), for LLaDA-8B-Base,
# iLLaDA-8B-Base and bert-base-uncased on the seven corpora.
# Same code, setting (leading space, re-tokenized arrangements) and precision
# as the sigma runs analysed so far; block_sigma_fb.py only additionally
# writes, per arrangement, each token's log-probability and the tokens per
# sentence block (pca24/sigblk/sigfb_tokens.patch, option --save-tokens).
#
# Start with start_sigblk.sh (nohup, log in run.log); watch with
# status_sigblk.sh.  Deliverable: sigblk_results.tgz in this folder.
#
#   GPUs     any number (one worker per GPU); planned: 4 x RTX 4090 (24 GB each)
#   disk     >= 60 GB (weights ~33 GB, results ~0.2 GB)
#   time     LLaDA ~21 s per text on one RTX 4090 (measured earlier), iLLaDA
#            similar, bert seconds; 1847 texts each: ~21 GPU-hours, ~5-6 h on
#            4 GPUs after ~20 min of setup (an estimate is printed after the
#            smoke run)
#
# Variables: MIN_TFLOPS (40; 0 skips the GPU check), SKIP_HEALTH=1,
#            LIMIT (texts per category, for a trial; empty = all)
#=====================================================================
set -uo pipefail
WORK="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$WORK"
: "${MIN_TFLOPS:=40}"; : "${SKIP_HEALTH:=0}"; : "${LIMIT:=}"
export HF_HOME="$WORK/hf" TOKENIZERS_PARALLELISM=false SIGMA_PREFIX_SPACE=1
RES="$WORK/results_sigblk"; LOGD="$WORK/logs"; Q="$WORK/queue"
mkdir -p "$RES" "$LOGD" "$Q/todo" "$Q/claimed" "$Q/done" "$Q/failed"
# model | mask id (empty = the tokenizer's) | dtype | texts per task
SPECS="GSAI-ML/LLaDA-8B-Base|126336|bfloat16|175
GSAI-ML/iLLaDA-8B-Base|5|bfloat16|175
bert-base-uncased||float32|1000"
CORPORA="graphcorpus graphcorpus_gpt Opus46 GPT54 GPT56 Gemini31 Fable5"
PATCHED_MD5=ccc3a3f14f0ab7295bff26ea3c91d5b5
die() { echo "STOP: $*"; exit 1; }
spec() { echo "$SPECS" | awk -F'|' -v m="$1" '$1 == m {print $'"$2"'}'; }
tagof() { basename "$1"; }

echo "=== 0. machine  $(date)"
nvidia-smi --query-gpu=index,name,memory.total,driver_version --format=csv || die "no GPU visible"
NG=$(nvidia-smi --query-gpu=index --format=csv,noheader | wc -l)
df -h "$WORK" | tail -1
free -g | head -2

echo "=== 1. bundle intact (md5, checked from inside this folder)"
md5sum -c --quiet MD5SUMS.txt || die "bundle files differ from MD5SUMS.txt"
[ "$(md5sum block_sigma_fb.py | cut -d' ' -f1)" = "$PATCHED_MD5" ] \
  || die "block_sigma_fb.py is not the version with --save-tokens"
echo "  ok"

echo "=== 2. dependencies"
python3 -c "import torch; print('  torch', torch.__version__, 'cuda', torch.version.cuda)" \
  || pip install --quiet -U torch
pip install --quiet -U "transformers>=4.51,<5" huggingface_hub scipy numpy || die "pip failed"
python3 - <<'PY' || exit 1
import torch, transformers, sys
print(f"  python {sys.version.split()[0]}  torch {torch.__version__}  transformers {transformers.__version__}")
assert torch.cuda.is_available(), "no CUDA"
for g in range(torch.cuda.device_count()):
    p = torch.cuda.get_device_properties(g); print(f"  gpu{g} {p.name} {p.total_memory/1024**3:.0f} GiB")
PY

if [ "$SKIP_HEALTH" != 1 ] && [ "$MIN_TFLOPS" != 0 ]; then
  echo "=== 2b. GPU health (bf16 8192x8192 matmul per GPU; stop below $MIN_TFLOPS TFLOPS)"
  nvidia-smi --query-gpu=index,temperature.gpu,power.draw,power.limit,clocks.sm,clocks.max.sm,clocks_throttle_reasons.active --format=csv
  python3 - "$MIN_TFLOPS" <<'PY' || exit 1
import sys, time, torch
lim = float(sys.argv[1]); bad = []
for g in range(torch.cuda.device_count()):
    d = f"cuda:{g}"; a = torch.randn(8192, 8192, dtype=torch.bfloat16, device=d); b = torch.randn_like(a)
    for _ in range(3): a @ b
    torch.cuda.synchronize(d); t = time.time()
    for _ in range(20): a @ b
    torch.cuda.synchronize(d); tf = 2 * 8192**3 * 20 / (time.time() - t) / 1e12
    print(f"  gpu{g}: {tf:6.1f} TFLOPS"); bad += [g] if tf < lim else []
if bad: print(f"STOP: slow GPU(s) {bad}; rent another pod (or MIN_TFLOPS=0 to go on)"); sys.exit(1)
PY
fi

echo "=== 3. self-test of block_sigma_fb.py on toy models (no weights)"
python3 -I block_sigma_fb_selftest.py > "$LOGD/selftest.log" 2>&1 || die "block_sigma_fb_selftest.py failed"
tail -1 "$LOGD/selftest.log" | sed 's/^/  /'

echo "=== 4. weights (one copy in $HF_HOME)"
python3 - $(echo "$SPECS" | cut -d'|' -f1) <<'PY' || die "download failed"
import sys, time
from huggingface_hub import snapshot_download
for rid in sys.argv[1:]:
    t0 = time.time()
    p = snapshot_download(repo_id=rid, max_workers=8,
        allow_patterns=["*.json", "*.safetensors", "*.py", "*.txt", "*.model", "tokenizer*", "vocab*", "merges.txt"])
    print(f"  {rid:<26} {time.time()-t0:5.0f}s  {p}")
PY
export HF_HUB_OFFLINE=1 TRANSFORMERS_OFFLINE=1

# one output file: setting, 24 arrangements, token values that add up to the totals
checkout() {
python3 -I - "$1" <<'PY'
import json, sys
d = json.load(open(sys.argv[1])); m = d["meta"]
assert m["save_tokens"] is True, "no token values"
assert d["records"], "no records"
worst = 0.0
for r in d["records"]:
    assert r["prefix_space"] is True and r["rearrange"] == "text", "wrong setting"
    P = r["perms"]; assert len(P) == 24, "not 24 arrangements"
    for e in P.values():
        assert sum(e["ntok"]) == len(e["tok_l2r"]) == len(e["tok_r2l"]), "token counts"
        worst = max(worst, abs(sum(e["tok_l2r"]) - e["ll_l2r"]), abs(sum(e["tok_r2l"]) - e["ll_r2l"]))
assert worst < 1e-3, f"token values do not add up to the totals ({worst})"
print(f"output check ok: {len(d['records'])} records, 24 arrangements, max |sum - total| {worst:.1e}")
PY
}
run_one() {   # model corpus shard(i/n or "") out log  [extra args]
  local m="$1" c="$2" sh="$3" out="$4" log="$5"; shift 5
  local mid dt; mid=$(spec "$m" 2); dt=$(spec "$m" 3)
  python3 block_sigma_fb.py --model "$m" ${mid:+--mask-token-id "$mid"} --dtype "$dt" --device cuda \
     --texts "texts/fixed_text_$c.json" --max-perms 24 --rearrange text --save-tokens \
     ${sh:+--shard "$sh"} "$@" --out "$out" > "$log" 2>&1
}

echo "=== 5. smoke run: each model, 1 text per category of Opus46"
for m in $(echo "$SPECS" | cut -d'|' -f1); do
  t=$(tagof "$m"); t0=$(date +%s)
  CUDA_VISIBLE_DEVICES=0 run_one "$m" Opus46 "" "$LOGD/smoke_$t.json" "$LOGD/smoke_$t.log" --limit 1 \
    || die "smoke run failed for $m (see logs/smoke_$t.log)"
  checkout "$LOGD/smoke_$t.json" | sed "s|^|  $t: |" || die "smoke output check failed for $m"
  sec=$(python3 -I -c "import json,sys; print(round(json.load(open(sys.argv[1]))['meta']['elapsed_sec']/2,1))" "$LOGD/smoke_$t.json")
  echo "  $t: $sec s per text (model load excluded; total $(( $(date +%s) - t0 )) s)"
  echo "$t $sec" >> "$LOGD/smoke_speed.txt"
done
python3 -I - "$NG" "$LOGD/smoke_speed.txt" <<'PY'
import sys
ng = int(sys.argv[1]); tot = sum(float(l.split()[1]) * 1847 for l in open(sys.argv[2]) if l.strip())
print(f"  estimate: {tot/3600:.1f} GPU-hours of scoring, about {tot/3600/ng:.1f} h on {ng} GPUs (+ model loads)")
PY

echo "=== 6. queue"
if [ "$(find "$Q" -name '*.task' | wc -l)" -eq 0 ]; then
  for c in $CORPORA; do
    n=$(python3 -I -c "import json,sys; d=json.load(open(sys.argv[1])); print(len(d['causal_texts'])+len(d['noncausal_texts']))" "texts/fixed_text_$c.json")
    for m in $(echo "$SPECS" | cut -d'|' -f1); do
      p=$(spec "$m" 4); ns=$(( (n + p - 1) / p )); t=$(tagof "$m")
      w=$([ "$t" = bert-base-uncased ] && echo 1 || echo 50)
      for i in $(seq 0 $((ns - 1))); do
        prio=$(printf "%07d" $(( 9999999 - n / ns * w )))
        printf "%s\t%s\t%d\t%d\n" "$m" "$c" "$i" "$ns" > "$Q/todo/${prio}__${t}__${c}__${i}-${ns}.task"
      done
    done
  done
fi
for t in $(ls "$Q/claimed" 2>/dev/null); do mv "$Q/claimed/$t" "$Q/todo/$t"; done
rm -f "$RES"/*.tmp.*
echo "  todo $(ls "$Q/todo" | wc -l)  done $(ls "$Q/done" | wc -l)  GPUs $NG"

echo "=== 7. scoring ($(date))"
LOADLOCK="$WORK/.loadlock"; rmdir "$LOADLOCK" 2>/dev/null
claim() { local t; for t in $(ls "$Q/todo" 2>/dev/null | sort); do
            mv "$Q/todo/$t" "$Q/claimed/$t" 2>/dev/null && { echo "$t"; return 0; }; done; return 1; }
worker() {
  local g="$1" t m c si sn tg out tmp log t0 pid rc nf=0
  while t=$(claim); do
    IFS=$'\t' read -r m c si sn < "$Q/claimed/$t"; tg=$(tagof "$m")
    out="$RES/sigfb_${tg}__${c}__${si}-${sn}.json"; tmp="$out.tmp.$g"; log="$LOGD/${t%.task}.log"
    if [ -s "$out" ]; then mv "$Q/claimed/$t" "$Q/done/$t"; continue; fi
    echo "  [gpu$g $(date +%H:%M:%S)] start $tg $c $si/$sn"; t0=$(date +%s)
    while ! mkdir "$LOADLOCK" 2>/dev/null; do sleep 2; done     # one model load at a time
    CUDA_VISIBLE_DEVICES=$g OMP_NUM_THREADS=2 run_one "$m" "$c" "$si/$sn" "$tmp" "$log" ${LIMIT:+--limit "$LIMIT"} &
    pid=$!
    while kill -0 "$pid" 2>/dev/null && ! grep -q '^# model=' "$log" 2>/dev/null; do sleep 2; done
    rmdir "$LOADLOCK"; wait "$pid"; rc=$?
    if [ "$rc" -eq 0 ] && checkout "$tmp" >> "$log" 2>&1; then
      mv "$tmp" "$out"; mv "$Q/claimed/$t" "$Q/done/$t"
      echo "  [gpu$g $(date +%H:%M:%S)] done  $tg $c $si/$sn  ($(( $(date +%s) - t0 )) s)"
    else
      rm -f "$tmp"; mv "$Q/claimed/$t" "$Q/failed/$t"; nf=$((nf + 1))
      echo "  [gpu$g $(date +%H:%M:%S)] FAILED $tg $c $si/$sn  (log: logs/${t%.task}.log)"
    fi
  done
  return $nf
}
pids=""; for g in $(seq 0 $((NG - 1))); do worker "$g" & pids="$pids $!"; done
for p in $pids; do wait "$p"; done
echo "  todo $(ls "$Q/todo" | wc -l)  done $(ls "$Q/done" | wc -l)  failed $(ls "$Q/failed" | wc -l)"
[ -z "$(ls "$Q/failed")" ] || die "some tasks failed: see logs/ ; to retry: mv queue/failed/* queue/todo/ && bash start_sigblk.sh"

echo "=== 8. completeness"
python3 -I - $(echo "$SPECS" | cut -d'|' -f1) <<'PY' || exit 1
import glob, json, os, sys
EXP = {"graphcorpus": 688, "graphcorpus_gpt": 159, "Opus46": 200, "GPT54": 200, "GPT56": 200, "Gemini31": 200, "Fable5": 200}
bad = 0
for m in sys.argv[1:]:
    tag = os.path.basename(m); row = []
    for c, n in EXP.items():
        keys = [(r["category"], r["index"]) for f in glob.glob(f"results_sigblk/sigfb_{tag}__{c}__*-*.json")
                for r in json.load(open(f))["records"]]
        ok = len(keys) == n and len(set(keys)) == n; bad += not ok
        row.append(f"{c} {len(keys)}{'' if ok else '!'}")
    print(f"  {tag:<18} " + "  ".join(row))
if bad: print("STOP: incomplete (marked !) -- fine only for a LIMIT trial"); sys.exit(1)
PY

echo "=== 9. pack"
{ echo "date $(date)"; nvidia-smi --query-gpu=index,name,driver_version --format=csv,noheader
  python3 -c "import sys,torch,transformers; print('python',sys.version.split()[0],'torch',torch.__version__,'transformers',transformers.__version__)"
  for m in $(echo "$SPECS" | cut -d'|' -f1); do echo "$m $(ls "$HF_HOME/hub/models--$(echo $m | sed 's|/|--|g')/snapshots/")"; done
  md5sum block_sigma_fb.py aoar_core.py order_intervention.py block_order_pll.py
} > "$LOGD/environment.txt"
# unpacks as sigblk_run/ (results/, logs_runpod/, MD5SUMS_results.txt); put it in pca24/
mkdir -p pack/sigblk_run && rm -rf pack/sigblk_run/* && cp -r results_sigblk pack/sigblk_run/results && cp -r logs pack/sigblk_run/logs_runpod
(cd pack/sigblk_run && find results -type f | sort | xargs md5sum > MD5SUMS_results.txt)
tar czf sigblk_results.tgz -C pack sigblk_run
ls -la sigblk_results.tgz; md5sum sigblk_results.tgz
echo "=== finished $(date). Download sigblk_results.tgz, then terminate the pod."
