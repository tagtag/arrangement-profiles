runpod_arlogp -- 設定1(先頭空白あり)の自己回帰モデルで、24通りの並べ方の Delta ("perms") と、並べ方そのものの log P ("logp") を保存して計算し直す

モデル: gpt2, gpt2-medium, gpt2-large, gpt2-xl, Qwen/Qwen3-4B-Base
コーパス: 私たちのコーパス(graphcorpus 688件)、ChatGPT のコーパス(graphcorpus_gpt 159件)、沙川の5コーパス(各200件)
2026-11-30 の Delta の再計算(runpod_delta1)と同じコード・設定・精度(float32)。違いは block_order_pll.py が "logp" も書くことだけ
(md5 1b99ab97919b36b84a4cf3ea3a1aecd5 = GitHub の版 + pca24/blkord_perms.patch + pca24/arlogp/blkord_logp.patch)。
Delta は逆順との差なので、log P の逆順で対称な部分(向きによらない並べ方のありそうさ)を落としている。それを見るための計算。

ポッド: RTX PRO 4500 x4 か A100 SXM x4(GPU 1枚あたり VRAM 24 GB 以上)、/workspace のディスク 40 GB 以上。
所要: 前回の A100 x4 で約25分(準備の15〜20分を除く)。

1. 手元の WSL2 で(ポッドを起動してから。runpod_arlogp.tgz、send_arlogp.sh、pod_setup_arlogp.sh を
   ~/RESEARCH/LLM2 の下か Windows のダウンロードフォルダに置いておく):
       cd ~/RESEARCH/LLM2
       bash $(find ~/RESEARCH/LLM2 /mnt/c/Users/*/Downloads -maxdepth 3 -name send_arlogp.sh 2>/dev/null | head -1)
   「Code is: ...」が出たらコードを控える(更新を聞かれたら Enter)。
2. ポッドで:
       mkdir -p /workspace && cd /workspace
       runpodctl receive (表示されたコード)
       bash arlogp_send/pod_setup_arlogp.sh
   展開、ファイルの照合、計算の起動まで一度に行う。様子は
       cd /workspace/arlogp_send/runpod_arlogp && bash status_arlogp.sh
   最初の数分で md5、transformers(Qwen3 を読めるか)、GPU の速さ(遅い GPU なら止まる)、自己テスト、
   gpt2 と Qwen3 の1件ずつの試し計算(Delta が log P の差と一致するかも確かめる)を通ってから本番に入る。
   止まったら run.log の最後の STOP: の行を見る。
3. 終わったら(status に arlogp_results.tgz が出たら)ポッドで:
       cd /workspace/arlogp_send/runpod_arlogp && runpodctl send arlogp_results.tgz
   手元の WSL2 で:
       cd ~/RESEARCH/LLM2 && runpodctl receive (表示されたコード)
       tar tzf arlogp_results.tgz | grep -c "results/blkord"     # 37 ならそろっている
       md5sum arlogp_results.tgz                                 # ポッドで出た値と同じか
   確かめてからポッドを Terminate する。
4. 化研で(arlogp_results.tgz を ~/LLM/sigma-order-pca24/pca24/ に置いて):
       conda activate r_env
       cd ~/LLM/sigma-order-pca24/pca24 && tar xzf arlogp_results.tgz     # pca24/arlogp_run/ ができる
       Rscript R/pca24_arlogp.R

失敗した作業があれば、ポッドの中で:  mv queue/failed/* queue/todo/ && bash start_arlogp.sh
(終わった作業はやり直さない)
