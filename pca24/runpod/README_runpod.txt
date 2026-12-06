runpod_delta1 -- 設定1(先頭空白あり)の自己回帰モデルの Delta_block を、24通りの並べ方の値("perms")も保存して計算し直す

モデル: gpt2, gpt2-medium, gpt2-large, gpt2-xl, Qwen/Qwen3-4B-Base
コーパス: 私たちのコーパス(graphcorpus 688件)、ChatGPT のコーパス(graphcorpus_gpt 159件)、沙川の5コーパス(各200件)
2026-11-26 の設定1の計算(runpod_prefix.tgz)と同じコード・設定・精度(float32)。違いは block_order_pll.py が "perms" も書くことだけ
(md5 0db9277438580cd2dac79f11bffff9d2 = GitHub の版 + pca24/blkord_perms.patch)。

ポッド: RTX 4090 x4 か A100 SXM x4(GPU 1枚あたり VRAM 24 GB 以上)、ディスク 40 GB 以上。

1. 手元の WSL2 で(ポッドを起動してから。runpod_delta1.tgz、send_delta1.sh、pod_setup_delta1.sh を
   ~/RESEARCH/LLM2 の下か Windows のダウンロードフォルダに置いておく):
       cd ~/RESEARCH/LLM2
       bash $(find ~/RESEARCH/LLM2 /mnt/c/Users/*/Downloads -maxdepth 3 -name send_delta1.sh 2>/dev/null | head -1)
   「Code is: ...」が出たらコードを控える(更新を聞かれたら Enter)。
2. ポッドで:
       cd /workspace
       runpodctl receive (表示されたコード)
       bash delta1_send/pod_setup_delta1.sh
   展開、ファイルの照合、計算の起動まで一度に行う。様子は
       cd /workspace/delta1_send/runpod_delta1 && bash status_delta1.sh
   最初の数分で md5、transformers(Qwen3 を読めるか)、GPU の速さ(遅い GPU なら止まる)、自己テスト、
   gpt2 と Qwen3 の1件ずつの試し計算を確かめてから本番に入る。止まったら run.log の最後の STOP: の行を見る。
3. 終わったら(status に delta1_results.tgz が出たら)ポッドで:
       cd /workspace/delta1_send/runpod_delta1 && runpodctl send delta1_results.tgz
   手元の WSL2 で:
       cd ~/RESEARCH/LLM2 && runpodctl receive (表示されたコード)
       tar tzf delta1_results.tgz | grep -c "results/blkord"     # 37 ならそろっている
   確かめてからポッドを Stop、Terminate する。
4. 化研で(delta1_results.tgz を ~/LLM/sigma-order/pca24/ に置いて):
       cd ~/LLM/sigma-order/pca24 && tar xzf delta1_results.tgz     # pca24/delta1/results/ ができる
       cd ~/LLM/sigma-order && bash pca24/submit_delta1.sh final    # 保存済みの設定1の値との照合 + PCA

失敗した作業があれば、ポッドの中で:  mv queue/failed/* queue/todo/ && bash start_delta1.sh
(終わった作業はやり直さない)
