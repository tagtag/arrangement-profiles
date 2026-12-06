runpod_sigblk -- 24通りの並べ方の sigma を、トークンごとの log P（左から右・右から左の両方）も保存して計算し直す

モデル: GSAI-ML/LLaDA-8B-Base（マスク 126336、bfloat16）、GSAI-ML/iLLaDA-8B-Base（マスク 5、bfloat16）、
        bert-base-uncased（float32）
コーパス: 私たちのコーパス(graphcorpus 688件)、ChatGPT のコーパス(graphcorpus_gpt 159件)、沙川の5コーパス(各200件)
これまでの sigma の計算と同じコード・設定（先頭空白あり、並べ替えてからトークン化）・精度。違いは
block_sigma_fb.py に --save-tokens を付けて、並べ方ごとに各トークンの log P と文ごとのトークン数も書かせることだけ
(md5 ccc3a3f14f0ab7295bff26ea3c91d5b5 = GitHub の版 + pca24/sigblk/sigfb_tokens.patch)。

ポッド: RTX 4090 x4（GPU 1枚あたり VRAM 24 GB 以上）、/workspace のディスク 60 GB 以上。
所要: 約5〜6時間（LLaDA と iLLaDA が1件あたり約20秒、bert は数秒。試し計算のあとに見込みを表示）。

1. 手元の WSL2 で(ポッドを起動してから。runpod_sigblk.tgz、send_sigblk.sh、pod_setup_sigblk.sh を
   ~/RESEARCH/LLM2 の下か Windows のダウンロードフォルダに置いておく):
       cd ~/RESEARCH/LLM2
       bash $(find ~/RESEARCH/LLM2 /mnt/c/Users/*/Downloads -maxdepth 3 -name send_sigblk.sh 2>/dev/null | head -1)
   「Code is: ...」が出たらコードを控える(更新を聞かれたら Enter)。
2. ポッドで:
       cd /workspace
       runpodctl receive (表示されたコード)
       bash sigblk_send/pod_setup_sigblk.sh
   展開、ファイルの照合、計算の起動まで一度に行う。様子は
       cd /workspace/sigblk_send/runpod_sigblk && bash status_sigblk.sh
   最初の20分ほどで md5、GPU の速さ(遅い GPU なら止まる)、自己テスト、重みの取得、3モデルの1件ずつの
   試し計算を確かめてから本番に入る。試し計算のあと「estimate: … h on 4 GPUs」と所要時間の見込みを出す。
   止まったら run.log の最後の STOP: の行を見る。
3. 終わったら(status に sigblk_results.tgz が出たら)ポッドで:
       cd /workspace/sigblk_send/runpod_sigblk && runpodctl send sigblk_results.tgz
   手元の WSL2 で:
       cd ~/RESEARCH/LLM2 && runpodctl receive (表示されたコード)
       tar tzf sigblk_results.tgz | grep -c "results/sigfb_"     # 37 ならそろっている
   確かめてからポッドを Stop、Terminate する。

失敗した作業があれば、ポッドの中で:  mv queue/failed/* queue/todo/ && bash start_sigblk.sh
(終わった作業はやり直さない)
