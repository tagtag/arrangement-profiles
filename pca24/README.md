# pca24 — 24通りの並べ方の値を各文章の24次元ベクトルとみた PCA

作成 2026-12-06。書かれた文章1件ごとに、4つの文 A、B、C、D の24通りの並べ方それぞれの値（σ または Δ_block）があるので、それを24次元のベクトルとみて PCA を行い、7つのコーパス（沙川のコーパス5つ、私たちのコーパス、ChatGPT のコーパス）の文章がどう配置されるかを見る。

- σ と Δ_block は別々の PCA。測定したモデルごと、設定（①、②-A、②-B）ごとにも別々の PCA（`sources.tsv` の1行が1つの PCA）。
- ベクトルはそのまま使う（並べ方ごとの平均を引くだけ。尺度はそろえない。文章ごとの中心化もしない）。
- Δ_block は Δ(π) = −Δ(π̄) なので、各文章の24個の和は0で、分散のある主成分は12個まで。
- 主成分の符号：書かれた順 ABCD の負荷量が正になる向き（その負荷量の絶対値が 1e-8 未満なら、絶対値最大の負荷量が正になる向き）。
- 図：色は文章を作った LLM（会社ごとに同じ系統の色：Anthropic は橙、OpenAI は緑、Google は青。沙川の Opus46 と Fable5、GPT54 と GPT56 は濃淡で区別）、記号はコーパス（丸：沙川のコーパス、三角：私たちのコーパス、四角：ChatGPT のコーパス）。PCA は全文章で1回。
- 因果の文章と非因果の文章をもっともよく分ける主成分の組（下）の図を各 PDF の1ページめに置く：1枚の図で、因果の文章を塗りつぶしの記号、非因果の文章を白抜きの記号で描き、各 LLM の因果の文章の平均（塗りつぶしの大きな記号）と非因果の文章の平均（白抜きの大きな記号）を線で結ぶ。2ページめ以降の PC1–PC2 などの図は、因果の文章と非因果の文章を左右の2枚に分ける。縁取りの大きな記号は、その LLM の文章の平均。
- 「もっともよく分ける組」：分散のある主成分（Δ_block は12個、σ は24個）のすべての組について、その2次元での因果の文章の平均と非因果の文章の平均のマハラノビス距離 D（因果・非因果それぞれの中の共分散をまとめたものを使う。線形判別と同じ基準）を求め、D が最大の組。あわせて、その2次元の判別得点で因果の文章が非因果の文章より大きい確率（AUC、同点は半分）を示す。組は結果を見て選んでいるので、D と AUC は同じデータで選んだ分だけ大きめに出る。図の中の文字は英語（correction/CLAIMS.md の英語の言い回し）。

## sources.tsv の行と入力

| 行 | 量 | モデル | 設定 | 入力 | コーパス |
|---|---|---|---|---|---|
| sigma_LLaDA | σ | LLaDA-8B-Base | ① | correction/data/runpod_prefix/results_sigma | 7つ |
| sigma_iLLaDA | σ | iLLaDA-8B-Base | ① | correction/data/runpod_illada/results_sigma | 7つ |
| sigma_bert-base | σ | bert-base-uncased | （WordPiece、どの作り方でも同じ） | correction/data/bert_sigfb、order-intervention/results_sigfb | 7つ |
| delta_l2r_LLaDA ほか2行 | Δ_block（log P = log P_l2r、ステップ 52 と同じ） | LLaDA、iLLaDA、bert-base | ① | σ と同じファイル | 7つ |
| delta1_gpt2 ほか4行 | Δ_block | gpt2 系4つ、Qwen3-4B-Base | ① | pca24/delta1/results（下の再計算で作る） | 7つ |
| delta2A_* 5行 | Δ_block | 同上 | ②-A | correction/data/runpod_ab/results_delta_2a | 私たち・ChatGPT のコーパスのみ |
| delta2B_* 5行 | Δ_block | 同上 | ②-B | correction/data/runpod_ab/results_delta_2b | gpt2 系は私たち・ChatGPT のコーパスのみ、Qwen3-4B は7つ |

MLM の保存値（σ と Δ_l2r の行）を計算したコード：LLaDA は `correction/data/runpod_prefix/code/`（runpod_prefix.tgz、md5 459f10d3…）、iLLaDA は `correction/data/runpod_illada/code/`（runpod_prefix2.tgz、md5 084aa02d…）。どちらも block_sigma_fb.py を `--dtype bfloat16`、先頭空白ありで走らせた（2026-12-07 に置いた。Python と fixed_text_*.json は order-intervention/ の同じ名前のファイルと同じで、16件・17件すべてが各一式の MD5SUMS.txt と一致する。確かめ方は各 code/README.md）。bert-base の σ は化研で走らせたもので、ジョブのスクリプトは残っていない。前の論文は float32 と書いており、文ごとの寄与の計算し直し（float32）とのずれもトークンあたり中央値 1.7e-6。

②-A・②-B の値は前の論文の計算（RunPod 4 × A100、2026-11-27、float32、先頭空白なし、②-A は --rearrange blocks、②-B は --rearrange text）。走らせたコードのうちリポジトリのほかの場所にない4つ（block_order_pll.py、rented_run_delta_ab.sh、start_ab.sh、status_ab.sh）を `correction/data/runpod_ab/code/` に置いた。残りの13ファイルは order-intervention/ の同じ名前のファイルと同じ。17ファイルすべてが `correction/data/runpod_ab/MD5SUMS_runpod_code.txt` と一致することは、`code/README.md` の1行で確かめられる。

自己回帰モデルの ① の Δ_block は、24通りの値が残っていない（引き継ぎメモの 9：化研・GitHub の block_order_pll.py は "perms" を保存しない）。そのため、"perms" を保存する1行のパッチ `blkord_perms.patch` を当てて、化研の CPU で計算し直す（下の 2）。②-A・②-B の沙川のコーパスの値（化研の results_blkord、results_blkord_retok）も24通りが残っていないが、今回は計算し直さない。

## 化研での手順

置き場所：`~/LLM/sigma-order/pca24`（`tar xzf pca24.tgz -C ~/LLM/sigma-order`）。R は `$HOME/miniconda3/envs/r_env/bin/Rscript`（別の場所なら `RSCRIPT=...` を付ける）。

### 1. 既存の値の PCA（すぐ投げられる）

    cd ~/LLM/sigma-order
    bash pca24/submit_pca24.sh

12コアのジョブ1本。PCA は1行あたり数秒で、全行でも1分かからない（手元の試験では2コアで約10秒）。delta1_* の行は入力がまだないので SKIPPED になる。

### 2. 設定①の Δ_block の再計算

第一案は RunPod（RTX 4090 ×4 か A100 SXM ×4、約45分）。借りられなければ化研の96コア（下の 2b）。

#### 2a. RunPod

送る一式は `bash pca24/runpod/make_bundle.sh <出力先>` で作る。できるのは3つ：`runpod_delta1.tgz`（パッチを当てた block_order_pll.py、pll_sigma.py ほか、7コーパス、実行用のスクリプト、MD5SUMS.txt）、`send_delta1.sh`（手元の WSL2 用。tgz の md5 を確かめてから runpodctl で送る）、`pod_setup_delta1.sh`（ポッド用）。中身は 2026-11-26 の設定①の計算（runpod_prefix.tgz）と同じコード・設定・精度（float32）で、違いは "perms" を書くことだけ。手順（一式の中の README_runpod.txt と同じ）：

    # 手元の WSL2（3つのファイルは ~/RESEARCH/LLM2 の下か Windows のダウンロードフォルダに置く）
    cd ~/RESEARCH/LLM2
    bash $(find ~/RESEARCH/LLM2 /mnt/c/Users/*/Downloads -maxdepth 3 -name send_delta1.sh 2>/dev/null | head -1)
    # ポッド
    cd /workspace
    runpodctl receive (表示されたコード)
    bash delta1_send/pod_setup_delta1.sh            # 展開、照合、起動（裏で動く）
    cd /workspace/delta1_send/runpod_delta1 && bash status_delta1.sh
    # 終わったら、ポッドで送って手元で受け取る
    runpodctl send delta1_results.tgz                # ポッド
    runpodctl receive (表示されたコード)             # 手元の WSL2（~/RESEARCH/LLM2）
    tar tzf delta1_results.tgz | grep -c "results/blkord"   # 37 ならそろっている

`rented_run_delta1.sh` は本番の前に、一式の md5、transformers が Qwen3 を読めるか（4.51 以上を入れる）、GPU の速さ（bf16 の行列積で 40 TFLOPS 未満の GPU があれば止まる）、自己テスト、gpt2 と Qwen3 の1件ずつの試し計算を確かめる。本番は GPU 1枚に作業者1人で、作業を待ち行列から取る。終わると、モデル×コーパスごとの件数がそろっているかを確かめて `delta1_results.tgz` にまとめる（結果、ログ、使ったモデルの版、結果の md5）。

化研で：

    tar xzf delta1_results.tgz -C ~/LLM/sigma-order/pca24/     # pca24/delta1/results/ ができる
    cd ~/LLM/sigma-order && bash pca24/submit_delta1.sh final   # 照合（check_delta1.txt）+ delta1_* の PCA

#### 2b. 化研の96コア

先に Qwen3-4B-Base の CPU での速さを測れる（12コアのジョブ1本、10〜20分）：

    bash pca24/submit_delta1.sh smoke
    cat pca24/delta1/smoke/d1smoke.o*

私たちのコーパスの6件について、Qwen3-4B-Base と gpt2-xl の1件あたりの秒数（読み込みを除く）と、96コアで全件にかかる時間の見込みを出す。Qwen3-4B-Base は d1big の作業者12人で分けるので、全件の時間はおよそ 1847 × (1件の秒数) ÷ 12。1件60秒なら約2.6時間、200秒なら約8.6時間で、ジョブの上限12時間を超える場合は、終わらなかった作業を `requeue` → `submit` で続きから回す。

    cd ~/LLM/sigma-order
    git apply pca24/blkord_perms.patch          # block_order_pll.py が "perms" を保存するようになる
    md5sum order-intervention/block_order_pll.py   # 0db9277438580cd2dac79f11bffff9d2 になる
    bash pca24/submit_delta1.sh check           # ログインノードで確認（下を参照）
    bash pca24/submit_delta1.sh plan            # 作業の一覧（106件）を作る
    bash pca24/submit_delta1.sh submit          # 12コア×8本 + 最後のジョブ1本
    bash pca24/submit_delta1.sh status          # 進み具合

RunPod の 2A・2B で使った block_order_pll.py（md5 0f50f4e4710773808a14e64eb1635d3e）は `correction/data/runpod_ab/code/` に置いた（2026-12-07。GitHub の版に perms を保存する1行と2行の注釈を足したもの。パッチを当てた版とは注釈だけが違う）。パッチの代わりにそれを置いてもよい。ジョブはこの2つの md5 のどちらかでないと動かない。

`check` で確かめること：

- **Qwen3-4B-Base を読める transformers か**（4.51 以上が必要）。`Qwen3 supported ... False` なら、Qwen3-4B-Base の作業は全部失敗する。新しい transformers の入った環境を `PYENV=venv`（`VENV=...`）か `PYENV=conda`（`CONDA_ENV=...`）で指定して `check` からやり直す。
- **モデルがキャッシュにあるか**。`MISSING` のものは、ログインノードで取ってくる（計算ノードからはネットにつながらない）：

      cd ~/LLM/sigma-order/order-intervention
      HF_HOME=<キャッシュの場所> MODELS="Qwen/Qwen3-4B-Base" sh icr_prefetch_pll_models.sh

  キャッシュの場所の既定は `$HOME/.cache/huggingface`（icr_job_blkord.sh と同じ）。別の場所（例 `/aptmp/$USER/hf`）なら、`check`・`plan`・`submit` のすべてに `HF_HOME=...` を付ける。Qwen3-4B-Base は約8 GB。

ジョブの組み方：作業（モデル、コーパス、分割番号）を1件1ファイルにして共有の待ち行列に置き、各ジョブの作業者が空いたら次の1件を取る（ファイルの名前の付け替えで取るので、同じ作業を2人が取ることはない）。モデルの読み込み時間が速い・遅いの見込みが外れても、ジョブの間で自然に釣り合う。

- `d1big` ×6本：作業者2人×6スレッド。Qwen3-4B-Base（float32 で約16 GB）を先に、なくなれば gpt2 系も取る。
- `d1small` ×2本：作業者4人×3スレッド。gpt2 系だけ。
- 1つのジョブの中では、モデルの読み込みは一度に1つ（読み込みの間は一時的にモデルの約2倍のメモリを使うので、46 GB の上限を超えないように）。
- 本数は `NBIG=6 NSMALL=2`（合計8本×12コア＝96コア）。SMALL キューは1ジョブ12コア・48 GB・12時間まで、1人96コアまで（化研の講習会資料 2024 年度版のキュー一覧）。

時間の目安：gpt2 系4つは、化研の results_blkord_sagawa の実績（8スレッドで沙川の200件に gpt2 155秒、medium 440秒、large 870秒、xl 1530秒）から、1847件で合わせて約60コア時間。Qwen3-4B-Base は CPU での実績がなく、gpt2 の27倍と仮定して約90コア時間。合わせて約150コア時間で、96コアなら2〜3時間（Qwen3 の速さ次第）。途中で止まっても、出来た分は残る（各作業の結果は終わった時に一度に書く）。

最後のジョブ（`d1final`、全ジョブが終わってから動く）：

1. 待ち行列が空かを確かめる。
2. `R/pca24_check_delta1.R`：計算し直した ① の値を、保存してある ① の値（runpod_prefix/results_delta、results_blkord_sagawa）と文章ごとに比べ、`pca24/out/check_delta1.txt` に書く。違うのは "perms" を保存するかどうかだけなので、書かれた順の Δ_block、トークン数 L、書かれた順の中央順位が一致するはず（CPU と A100 の float32 の差で 1e-5 程度）。全行 `ok` なら `ALL ROWS ok`。
3. 全作業が終わっていれば、delta1_* の5行の PCA。

失敗した作業があれば：`bash pca24/submit_delta1.sh status` で確かめ、`requeue`（実行中のジョブがなければ、取られたまま終わっていない作業も戻す）→ `submit`。

## 出力（pca24/out/）

| ファイル | 中身 |
|---|---|
| `<行>/pca_<行>.pdf` | 1ページ：因果の文章と非因果の文章をもっともよく分ける主成分の組（塗りつぶし＝因果、白抜き＝非因果）。2〜4ページ：PC1–PC2、PC1–PC3、PC2–PC3（左が因果の文章、右が非因果の文章、同じ目盛り）。5ページ：生成した LLM ごとの小さな図（灰色は全文章）。6ページ：寄与率と PC1〜PC3 の負荷量（24通り、先頭の文で4つに区切る） |
| `<行>/separation.tsv` | 主成分のすべての組の D と AUC（D の大きい順） |
| `<行>/scores.tsv` | 各文章の主成分得点（PC1〜PC10） |
| `<行>/loadings.tsv` | 24通りの並べ方の負荷量 |
| `<行>/variance.tsv` | 分散、寄与率、累積寄与率 |
| `<行>/centroids.tsv` | コーパス×生成した LLM×因果/非因果ごとの PC1〜PC3 の平均と標準偏差 |
| `<行>/vectors.tsv.gz` | PCA に入れた24次元ベクトルそのもの（文章の id、コーパス、生成した LLM 付き） |
| `<行>/log.txt` | 入力ファイルと md5、件数、読み込みの確認、書かれた順の中央順位と値の中央値 |
| `summary.tsv` | 全行の件数、PC1〜PC5 の寄与率、もっともよく分ける組と D、AUC |
| `check_delta1.txt` | 再計算の確認（上の 2） |
| `logs/` | ジョブのログ |

## 確かめたこと（手元、2026-12-06）

- `Rscript R/pca24_run.R --selftest`：並べ方の名前（"2,0,1,3" → CABD）と逆順の対応、3種類の読み込み、Δ の反対称性、仕込んだ型を PC1 が取り出すこと、図の出力、分散の小さい主成分にだけ仕込んだ群の差を「もっともよく分ける組」が拾うこと（D も仕込んだ値に近い）。ALL CHECKS PASS。
- GitHub の d00276d のデータで全行を実行：σ・Δ_block の3つの MLM は各1847件、②-A・②-B は847件（Qwen3-4B の②-B は1847件）。log.txt の書かれた順の中央順位と値の中央値は、correction/logs の 45_sigma_midrank.log と 52_mlm_delta_l2r.log の数値と一致。
- 再計算の流れ（待ち行列、作業者、出力の確認、最後のジョブ）は、モデルの代わりに決まった点数を返す仮の採点器で、7コーパス106件を通した（実際のモデルの値の一致は化研で `check_delta1.txt` を見る）。
- RunPod の一式：MD5SUMS.txt の照合、パッチを当てた block_order_pll.py の md5（0db92774…）、7コーパスの md5（RunPod の 2A・2B と論文で使ったものと同じ）を確かめた。実行用スクリプトの待ち行列・出力の確認・件数の確認・まとめの部分を仮の採点器で通し、できた `delta1_results.tgz` を pca24/ に展開して `submit_delta1.sh final`（照合と PCA）まで通した。GPU、pip、重みのダウンロード、実際のモデルでの試し計算の部分は、手元では動かしていない（ポッドで最初に確かめる）。

## Δ の巡回の型：pca24_cyclic.R（2026-12-06）

PCA の出力（各行の vectors.tsv.gz）から、Δ の PC4（巡回の型）と、巡回の型を固定した対比の判別力を出す。対比 c = （ABCD・BCDA・CDAB・DABC の和）−（その逆順 DCBA・ADCB・BADC・CBAD の和）。4つの巡回では各文が各位置にちょうど1回ずつ来る（ラテン方陣）ので、どの文がどこにあるかの効果は打ち消され、隣り合う組 AB・BC・CD・DA とその逆向きの差だけが残る。Δ では c は巡回4つの和の2倍。1コアで約30秒。

    Rscript R/pca24_cyclic.R --selftest
    Rscript R/pca24_cyclic.R --in out --out out/cyclic

出すもの：(1) 全行の PC4 の分散の割合、PC4 の負荷と巡回の型の相関、PC4 の得点の AUC（コーパス群別）、巡回の型にいちばん近い主成分とその AUC；(2) 全行の対比 c の AUC、層別ブートストラップの95%区間（2000回、seed 1）、Wilcoxon の p；(3) 自己回帰モデルの設定①・②-A・②-B を同じ847件（我々のコーパスと ChatGPT コーパス）で比べた対比の AUC、設定間の最大の差、比較として書かれた順の中央順位（前の論文の統計量）の AUC と非因果の中央値 − 0.5。セルフテストは、ラテン方陣であること、位置の効果が消えること、仕込んだ巡回の型を見つけること、効果なしで AUC が0.5付近になることを確かめる。

出力（out/cyclic/）：pc4.tsv、cyclic_contrast.tsv、settings.tsv、settings_spread.tsv、log.txt（入力の md5 つき）。

結果（log.txt）：

- PC4 は Δ の多くの行で巡回の型と一致する（相関 0.82〜0.99）。例外は bert-base の Δ_l2r（0.02）と、②-B の gpt2・gpt2-medium・gpt2-large（0.24〜0.60。巡回の型は PC5 に出る）。
- PC4 だけの AUC（全コーパス、①）：gpt2 0.585、medium 0.664、large 0.661、xl 0.665、Qwen3-4B 0.711；LLaDA Δ_l2r 0.691、iLLaDA 0.716。
- 対比 c の AUC（全コーパス、①）：gpt2 0.609、medium 0.677、large 0.686、xl 0.685、Qwen3-4B 0.736；LLaDA Δ_l2r 0.734、iLLaDA 0.736；bert-base Δ_l2r 0.535。σ では 0.50〜0.53（LLaDA 0.519、iLLaDA 0.501、bert 0.527）。
- 設定①・②-A・②-B の対比 c の AUC の差は、5モデル × 2コーパスで最大 0.040（Qwen3-4B、ChatGPT コーパス）。各 AUC の95%区間の幅（ChatGPT コーパスで ±0.06〜0.09、我々のコーパスで約 ±0.04）より小さい。
- 書かれた順の中央順位は、非因果の文章の中央値 − 0.5 が②-A だけ +0.31〜+0.40（①は −0.06〜+0.10、②-B は −0.02〜+0.06）。トークンの継ぎ目が A で始まる並べ方を押し上げるため。

## Δ の巡回の型は σ ではなぜ見えないか：pca24_cyclic_dirs.R（2026-12-07）

巡回の対比 c（ABCD、BCDA、CDAB、DABC の和 − その逆順 DCBA、ADCB、BADC、CBAD の和）は逆順で符号が変わるので、σ では反対称の半分に入る。その半分は σ(π) − σ(逆順π) = Δ_l2r(π) − Δ_r2l(π)、つまり2方向の差。そこで、保存してある σ の計算の ll_l2r と ll_r2l（sources.tsv の σ の3行、pca24_sigma_l2r_r2l.R と同じ値）から、log P_l2r/T、log P_r2l/T、σ（= 差）、2方向の平均 (log P_l2r + log P_r2l)/(2T) のそれぞれで c を求め、因果と非因果を比べる（AUC、層別ブートストラップ 95% CI、B = 2000、seed 1、Wilcoxon）。平均と l2r の AUC の差は同じ再標本で対にした CI。再標本の前に文章を決まった順（コーパス|種類|番号のバイト順）に並べるので、CI はロケールによらない。新しいモデル計算はない。1コアで約25秒。

    Rscript R/pca24_cyclic_dirs.R --selftest
    Rscript R/pca24_cyclic_dirs.R            # → out/cyclic_dirs/cyclic_by_direction.tsv、mean_vs_l2r.tsv、log.txt

手元での md5（数値を有効数字10桁に丸める前）：cyclic_by_direction.tsv f005d4c86a062459b4a45e133da0a195、mean_vs_l2r.tsv 470f85167e1e3122d01e072adc6c6d6e。丸めたあとは 1f9deaa3456ba3551b2535b737bb8844、ac302fc5ed29c16947756b5b9878c9e6（下の「古い表を残さない仕組み」）。

自己テスト：両方向に共通の巡回の型を植えると l2r と r2l で見つかり σ では AUC 0.5 付近、方向ごとの独立な雑音があると平均の AUC が上がる。

結果（巡回の対比の AUC、全コーパス）：

| | l2r | r2l | σ | 2方向の平均 |
|---|---|---|---|---|
| LLaDA | 0.734 [0.710, 0.757] | 0.697 [0.672, 0.721] | 0.519 [0.493, 0.547] | 0.774 [0.752, 0.794] |
| iLLaDA | 0.736 [0.712, 0.759] | 0.724 [0.702, 0.747] | 0.501 [0.476, 0.527] | 0.798 [0.778, 0.817] |
| bert | 0.535 | 0.500 | 0.527 | 0.520 |

- LLaDA と iLLaDA の巡回の型は2方向の両方にある（l2r の値は設定①の Δ の AUC 0.734、0.736 と同じ）。因果の文章での c の平均もほぼ同じ（LLaDA l2r +0.181、r2l +0.182）。σ は2方向の差なので打ち消し合い、AUC 0.50〜0.52。理想的なモデルなら log P_l2r = log P_r2l なので、同時確率の性質である巡回の好みは σ に出ないのが正しい。σ の分け方（対称・反対称）で見落としたのではない。
- 2方向を平均すると l2r だけより良くなる：LLaDA +0.040 [0.021, 0.059]、iLLaDA +0.062 [0.043, 0.080]（3コーパス群すべてで CI が正）。方向ごとのばらつきが平均で減るためと読める。
- bert はどの方向でも巡回の型がない（Δ の PC4 が巡回の型にならなかったのと同じ）。

## 向きによらない部分：2方向の平均の log P（pca24_meanlogp.R、2026-12-07）

マスク言語モデルの文章ごとの48個の数 L(π) = log P_l2r/T と R(π) = log P_r2l/T は、平均 M = (L + R)/2 と差 σ = L − R に分けられ、それぞれ逆順で対称・反対称な半分（12 + 12）に分かれる。M の反対称な半分 = (Δ_l2r + Δ_r2l)/2（巡回の型）、σ の反対称な半分 = Δ_l2r − Δ_r2l、σ の対称な半分 = A の両端の効果。残る **M の対称な半分**（向きによらない並べ方のありそうさ、水準を含む）は、どの Δ にもどの σ にも入らない。これを σ と同じ手順（pca24_sigma_direction.R の関数をそのまま使う）で調べ、加えて「向きを問わない隣接」を見る。保存してある σ の計算の ll_l2r と ll_r2l を使い、新しいモデル計算はない。1コアで約20秒。

    Rscript R/pca24_meanlogp.R --selftest
    Rscript R/pca24_meanlogp.R            # → out/meanlogp/（isotypic.tsv、sym_anti.tsv、holdout.tsv、adjacency.tsv ほか、log.txt）

結果を見る前に決めたこと：(1) M を σ と同じ手順で（S_4 の成分、対称・反対称、コーパス群をまたぐ持ち越し、文ごとの両端の効果）。比較として L だけ（自己回帰モデルが与えるもの）の S_4 の成分。(2) 向きを問わない隣接：文の組ごとに「隣り合う12通りの平均 − 離れた12通りの平均」を因果と非因果で比べる。主な対比は、書かれた順で続く組（AB、BC、CD）と、ほかの組（AC、BD、AD）の差。その二次の部分（[2,2]、文の位置の効果を除いたもの）も。二次の部分では組とその補の組が一致する（AB = CD、BC = AD、AC = BD）。σ と L の隣接の行は探索（σ は sigblk の結果を見たあと）。

結果（LLaDA / iLLaDA。bert-base はほぼ分けない）：

- M 全体の LDA の交差検証 AUC は 0.851 / 0.875。対称な半分から水準を除いた11次元だけで 0.748 / 0.826、反対称な半分は 0.813 / 0.827 で、向きによらない部分が巡回の型の部分と同じくらい分ける。水準（1次元）は 0.537 / 0.548 で、コーパス群をまたぐと向きが逆になる（AUC 0.29〜0.35）。
- 水準を除いた対称な11次元はコーパス群をまたいで持ち越せる：沙川 → 我々 0.742 / 0.850、我々 → 沙川 0.730 / 0.803、ChatGPT のコーパスへ 0.83〜0.90。σ の対称な半分（0.54〜0.58）よりずっと強い。
- 中身は、書かれた順で続く文どうし（因果の鎖でつながった文）が、向きを問わず隣り合っていること。続く組 − ほかの組（因果 − 非因果、トークンあたり）は +0.020 (t 18.3) / +0.024 (t 23.9)。3コーパス群すべてで t 7.9〜16.8、生成 LLM 別では 8/8（t 5.1〜13.0）。この1つの量だけで AUC 0.734 / 0.795（巡回の対比の2方向の平均 0.774 / 0.798 と同じくらい）。
- 位置の効果を除いた二次の部分でも残る：+0.014 (t 15.5) / +0.016 (t 20.2)。分け方で見ると {AB と CD が隣り合う} が正（+0.012 / +0.013）、{AC と BD} が負、{AD と BC} はほぼ0。
- 一次の対称な部分では、端の文（A と D）が両端に、中の文（B と C）が真ん中に来る並べ方が因果で好まれる（item_quad × pos_quad、t 10.5 / 14.0）。
- L だけだと弱い（続く組の対比 t 14.2 / 18.1、AUC 0.684 / 0.728）。巡回の型と同じく、2方向の平均のほうがよい。
- σ には出ない（続く組の対比の AUC 0.48）。2方向に共通する性質なので、差の σ では消える。

表の数値は有効数字10桁で書く（行列の積は BLAS の違いで最後の桁が変わるため。手元は参照 BLAS、化研は別の BLAS で、丸める前は表示の桁は同じで md5 だけが違った）。生成 LLM の行はバイト順に並べる（化研のロケールでは大文字小文字を区別しない順になり、行の順が変わっていた）。手元での md5：adjacency.tsv 7a02648b4dfbb4c1c0b03bf2de2210c9、isotypic.tsv 29b99fa8e898f5dd158a8b92521c3ee5、sym_anti.tsv 1c89112d40fbb9c8dbb72b50b10a1bd3、holdout.tsv 2cd1c878a70fd77453b8b10a6226a57b、sentence_effects.tsv ec8fdaba5b130f59de90a2ba947fab5a（表9つとも化研でも一致）。

## 自己回帰モデルの log P そのもの：arlogp（2026-12-07）

自己回帰モデルで保存してあるのは Δ（逆順との差）だけで、log P の逆順で対称な部分（向きによらない並べ方のありそうさ）を落としている。マスク言語モデルではこの部分が強く分けた（pca24_meanlogp.R）ので、自己回帰モデルでも見る。

- 計算（RunPod）：block_order_pll.py に、Δ を保存する pca24/blkord_perms.patch（delta1 の再計算と同じ）と、並べ方の log P も保存する1行のパッチ pca24/arlogp/blkord_logp.patch を当てる（md5 5d2ac533… → 0db92774… → 1b99ab97919b36b84a4cf3ea3a1aecd5）。ほかは delta1 の再計算と同じ（gpt2、gpt2-medium、gpt2-large、gpt2-xl、Qwen3-4B-Base、設定①、float32、37個の作業）。各ファイルで Δ = (logp − 逆順の logp)/T を確かめてから受け取る。
- 束：`bash pca24/arlogp/make_bundle.sh OUTDIR` → runpod_arlogp.tgz、send_arlogp.sh、pod_setup_arlogp.sh。手順は pca24/arlogp/README_runpod.txt。結果 arlogp_results.tgz は pca24/ で展開すると pca24/arlogp_run/。
- 照合と解析（R）：

      Rscript R/pca24_arlogp.R --selftest
      Rscript R/pca24_arlogp.R            # pca24/arlogp_run を読む → out/arlogp/

  照合：1847件 × 5モデル、Δ と logp の整合（< 1e-9）、保存してある delta1 の Δ との差と巡回の対比の AUC（新旧）。解析は結果を見る前に決めた：X = logp/T を pca24_meanlogp.R の M と同じ手順で（S_4 の成分、対称・反対称、コーパス群をまたぐ持ち越し、文ごとの効果、向きを問わない隣接。主な対比は続く組 AB・BC・CD とほかの組の差）。手元では、マスク言語モデルの l2r の値を logp に見立てた作りものの結果で通し、pca24_meanlogp.R の l2r の行と同じ数値（LLaDA の LDA 交差検証 AUC 0.831、続く組の対比の AUC 0.684）が出ることを確かめた。

実行：2026-12-07、RunPod の RTX PRO 4500 Blackwell ×4、計算は約20分（起動から受け取りまで約30分、約 $1.5）。arlogp_results.tgz（4.5 MB）md5 d00a65584326e37a950ca907d6771bdc。

照合（out/arlogp/log.txt）：5モデルとも 1847件、Δ と logp の整合は最大 9e-16。保存してある delta1 の Δ との差はトークンあたり中央値 5e-7〜3e-6、最大 3.5e-4（float32 を別の型の GPU で計算したため。delta1 は A100）。巡回の対比の AUC は新旧で小数3桁まで同じ（0.609、0.677、0.686、0.685、0.736）。最初の実行は「中央値 > 1e-6 なら CHECK」としていて gpt2、gpt2-medium、Qwen3-4B に CHECK が出たので、基準を「中央値 > 1e-5 か AUC の差 > 0.005」に直して実行し直した。

結果（gpt2 / gpt2-medium / gpt2-large / gpt2-xl / Qwen3-4B、X = logp/T）：

- LDA の交差検証 AUC：全体 0.719 / 0.779 / 0.782 / 0.792 / 0.832。反対称な半分（Δ と同じ情報）だけだと 0.626 / 0.701 / 0.705 / 0.706 / 0.758 で、対称な半分を足すと上がる。対称な半分から水準を除いた11次元だけで 0.616 / 0.667 / 0.654 / 0.680 / 0.705。水準はコーパス群をまたぐと向きが逆（AUC 0.24〜0.45）。
- 水準を除いた対称な11次元はコーパス群をまたいで持ち越せる：沙川 → 我々 0.56〜0.68、我々 → 沙川 0.62〜0.70、ChatGPT のコーパスへ 0.58〜0.73（すべて p < 0.05）。
- 向きを問わない隣接（事前に決めた対比）：続く組 − ほかの組（因果 − 非因果）は +0.008 (t 8.7) / +0.013 (t 12.3) / +0.012 (t 10.8) / +0.014 (t 12.1) / +0.017 (t 10.0)。5モデル × 3コーパス群の15通りすべてで正（t 1.7〜10.5）、位置の効果を除いた二次の部分でも15通りすべて正（t 3.4〜12.1、{AB と CD} が正、{AC と BD} が負）。生成 LLM 別では 40/40 で正。この1つの量の AUC は 0.61〜0.66。
- 一次の対称な部分は、マスク言語モデルと同じく、端の文 A と D が両端、中の文 B と C が真ん中を好む（item_quad × pos_quad、t 3.9〜5.3）。
- まとめ：向きを問わない隣接の効果は自己回帰モデルにもある。大きさは2方向の平均をとったマスク言語モデル（続く組の対比 +0.020 / +0.024、AUC 0.73 / 0.80）の半分ほどで、マスク言語モデルの1方向だけ（L、AUC 0.68 / 0.73）に近い。

## σ の判別成分の規則性：pca24_sigma_direction.R（2026-12-06）

PCA の出力（各行の vectors.tsv.gz）を読み、因果と非因果を分ける成分がどこにあるかを調べる。計算は1コアで約20秒なので、qsub は不要（化研のログインノードでも手元でも動く）。

    Rscript R/pca24_sigma_direction.R --selftest
    Rscript R/pca24_sigma_direction.R --in out --out out/sigma_direction

やっていること：

1. 24次元を対称群 S_4 の5つの成分に分ける（Diaconis 1988）。[4] 全体の水準（24通りの平均）、[3,1] 一次（どの文がどの位置か）、[2,2]・[2,1,1] 二次（文の組と位置の組）、[1,1,1,1] 偶奇。各成分だけ、各成分を抜いたもので LDA（D と10分割×5回の交差検証 AUC）。Δ は逆順で符号が変わるので [3,1] と [2,1,1] にしか成分がない（巡回の型は [2,1,1] の中にある）。
2. 一次の部分を「文（書かれた位置 A–D）の一次・二次・三次の対比」×「並べた位置の一次・二次・三次の対比」の9個の正規直交基底で書く。文の一次×位置の一次は書かれた順とのスピアマン相関、位置の二次は「両端か真ん中か」で、逆順に対して対称。
3. 逆順に対して対称な半分と反対称な半分（各12次元）に分ける。σ(π) − σ(逆順 π) = Δ_l2r(π) − Δ_r2l(π) が厳密に成り立つので、σ の反対称な半分は (Δ_l2r − Δ_r2l)/2、対称な半分はどの Δ からも決まらない。
4. 一つのコーパス群（沙川の5コーパス、または我々の Claude/Gemini コーパス）で LDA を当てはめ、他のコーパス群で AUC を出す（一方向の Wilcoxon）。
5. 文ごとの「両端（先頭か末尾）に置いたときの平均 − 真ん中に置いたときの平均」を各文章で求め、因果と非因果を比べる（4文の値の和は各文章で0）。コーパス群別、生成 LLM 別。文 A の長さ（語数）とコーパス群を入れた回帰でも確かめる。

出力（out/sigma_direction/）：isotypic.tsv、poly_coef.tsv、sym_anti.tsv、holdout.tsv、sentence_effects.tsv、length_control.tsv、sentence_words.tsv、first_order_tables.tsv/.pdf、sentence_edge_effects.pdf、log.txt（入力の md5 つき）。

結果（化研の out/ に対して実行、log.txt）：

- σ の因果・非因果の差は [4]（全体の水準）と [3,1]（一次）にあり、二次の成分にはほとんどない。Δ は逆に [2,1,1] が主（Qwen3-4B ①：[2,1,1] だけで交差検証 AUC 0.746、全体 0.758）。ただし Δ で [2,1,1] が主なのは D と交差検証の AUC で見たとき（bert-base を除く8行中7行）で、[3,1] は分散の 0.85〜0.93、因果と非因果の平均の差の 0.52〜0.98 を持つ（分けない向きのばらつきが大きい）。論文の C8 はこの書き方にした（2026-12-07）。
- 全体の水準：bert で最も強い（それだけで AUC 0.657）が、因果のほうが低いのは沙川のコーパスと我々の Claude/Gemini コーパスで、ChatGPT コーパスでは逆。沙川で当てはめた向きを ChatGPT コーパスに当てると AUC 0.344。コーパス間で持ち越せない。
- 反対称な半分（= (Δ_l2r − Δ_r2l)/2）もコーパス間で持ち越せない（iLLaDA 0.475–0.525、bert 0.506–0.603）。
- 対称な半分から水準を除いた11次元はコーパス間で持ち越せる：沙川 → 我々 AUC 0.573 / 0.582 / 0.556、我々 → 沙川 0.564 / 0.581 / 0.541（LLaDA / iLLaDA / bert、p ≤ 0.013）。
- その一次の中身は「両端か真ん中か」で、文 A（書かれた最初の文）について一貫している：因果の文章では A を両端に置くと真ん中に置くより σ が低く、非因果ではそうならない。差（因果 − 非因果、σ/トークン）と t：LLaDA −0.011（t −4.0）、iLLaDA −0.015（−5.8）、bert −0.027（−5.6）。3モデル × 3コーパス群の9通りすべてで負（沙川 t −2.7〜−3.9、我々 −2.7〜−4.1、ChatGPT −1.6〜−2.3）。生成 LLM 別では24通り中22通りが負（例外は GPT54 の LLaDA と bert）。A の相対的な長さとコーパス群を入れても因果の係数は t −4.0 / −5.7 / −5.6。
- 先頭か末尾か（一次の位置の対比）の向きはコーパス群やモデルで変わる。
- 注意：この「A を両端に置く効果」は、全データの表を見てから選んだもの。コーパス間の持ち越しで確かめたのは対称な半分（11次元）と位置の二次の列（3次元）の LDA まで。A の効果だけを事前に決めた検定は、新しいデータで行う必要がある。

## A の両端の効果は l2r と r2l のどちらから来るか：pca24_sigma_l2r_r2l.R（2026-12-06）

block_sigma_fb.py の結果に並べ方ごとに保存してある ll_l2r と ll_r2l を読み（sources.tsv の σ の行と同じファイル）、トークンあたりの log P_l2r、log P_r2l、σ（= 差）、平均（= 和/2）のそれぞれで、文ごとに「先頭 − 真ん中」「末尾 − 真ん中」「両端 = (先頭 + 末尾)/2」「先頭 − 末尾」を求め、因果と非因果を比べる（Welch、コーパス群別、生成 LLM 別）。新しいモデル計算はない。1コアで約7秒。

    Rscript R/pca24_sigma_l2r_r2l.R --selftest
    Rscript R/pca24_sigma_l2r_r2l.R --vectors out --out out/sigma_l2r_r2l

確認：(ll_l2r − ll_r2l)/T と保存してある sigma_fb の差 0、本文がコーパスのファイルと一致、PCA の入力（out/<行>/vectors.tsv.gz）と同じ1847件で σ の差 ≤ 5e-11。出力：direction_effects.tsv、direction_effects_A.pdf、log.txt。

理想的なモデルなら log P_l2r = log P_r2l（同じ同時分布の2通りの分解）なので、σ は2つの組み立て順の食い違いだけを測る。両方向に共通する好みは σ で消える。

結果（文 A、因果 − 非因果、トークンあたり、全コーパス）：

| | 先頭 | 末尾 | 両端 | 先頭 − 末尾 |
|---|---|---|---|---|
| LLaDA l2r | +0.020 | −0.018 | +0.001 (t 0.6) | +0.038 (t 8.6) |
| LLaDA r2l | +0.031 | −0.007 | +0.012 (t 5.4) | +0.038 (t 7.5) |
| LLaDA σ | −0.011 | −0.011 | −0.011 (t −4.0) | −0.000 (t −0.1) |
| iLLaDA l2r | +0.015 | −0.009 | +0.003 (t 1.5) | +0.024 (t 5.8) |
| iLLaDA r2l | +0.034 | +0.000 | +0.017 (t 8.6) | +0.034 (t 8.0) |
| iLLaDA σ | −0.020 | −0.009 | −0.015 (t −5.8) | −0.010 (t −1.6) |
| bert l2r | −0.000 | −0.018 | −0.009 (t −2.6) | +0.018 (t 2.5) |
| bert r2l | +0.012 | +0.024 | +0.018 (t 4.8) | −0.012 (t −1.6) |

- LLaDA と iLLaDA：因果の文章で A を末尾より先頭に置くほうを好む度合い（先頭 − 末尾）は、l2r と r2l でほぼ同じ（LLaDA 0.038 と 0.038）で、σ では消える。σ に残る両端の効果は r2l から来る：r2l の両端はどのコーパス群でも正（LLaDA t 3.3 / 3.5 / 4.2、iLLaDA 6.4 / 5.5 / 2.9）、l2r の両端はどのコーパス群でもほぼ0。
- bert：l2r（負）と r2l（正）の両方が効き、先頭 − 末尾は2方向で符号が逆。
- 3モデル共通なのは「r2l の両端が正」で、3モデル × 3コーパス群の9通りすべて（t 2.9〜6.4）。生成 LLM 別では iLLaDA 8/8、LLaDA と bert 7/8 が正（例外は GPT54）。
- 保存してあるのは並べ方ごとの合計だけで、文ごとの寄与は分けられない。トークンごとに計算し直して分けた結果は次の節（sigblk）。

## r2l の A の両端の効果はどの文のトークンが担うか：トークンごとの再計算（sigblk、2026-12-06）

保存してある σ の結果には並べ方ごとの合計（ll_l2r、ll_r2l）しかないので、文ごとの寄与を分けるためにトークンごとの log P を残して計算し直した。

- 計算：block_sigma_fb.py に `--save-tokens` を足す短いパッチ `sigblk/sigfb_tokens.patch` だけを Python に加える（GPU でモデルを動かす部分は PyTorch なので Python のまま。新しい Python のプログラムは作らない）。並べ方ごとに、各トークンの log P（tok_l2r、tok_r2l、文章の順）と文ごとのトークン数（ntok）を書かせる。ほかはこれまでの σ と同じ（先頭空白あり、並べ替えてからトークン化、LLaDA と iLLaDA は bfloat16、bert は float32）。モデル3つ × 7コーパス（1847件ずつ）、37個の作業。
- パッチ：GitHub の block_sigma_fb.py（md5 ee89102e…）→ パッチ後 md5 ccc3a3f14f0ab7295bff26ea3c91d5b5。`--save-tokens` を付けないときの動作と出力は変わらない（既存の自己テスト block_sigma_fb_selftest.py がパッチ前と同じ出力で通る）。トークンの値の並びは、小さな模型で各ステップの値と照合（72トークン、最大の差 4.8e-7）。
- 束：`bash pca24/sigblk/make_bundle.sh OUTDIR` → runpod_sigblk.tgz（コード、7コーパス、手順）、send_sigblk.sh（手元の WSL2）、pod_setup_sigblk.sh（ポッド）。手順は sigblk/README_runpod.txt。結果は sigblk_results.tgz で、pca24/ で展開すると pca24/sigblk_run/（results/ に37個の JSON、logs_runpod/、MD5SUMS_results.txt）。
- 実行：2026-12-06、RunPod の RTX PRO 4500 Blackwell ×4（RTX 4090 は1ポッド3枚までだったため）、16:20〜20:22（日本時間）、約 $12。1件あたり LLaDA と iLLaDA は私たちのコーパスで約22秒、bert は約2秒。試し計算のあとの見込み（1.7時間）は短すぎた：試し計算の Opus46 の2件が短い文章（32〜33トークン、全体の平均は約47）で、時間はトークン数のほぼ2乗に比例するため。sigblk_results.tgz（43 MB）md5 f780064ab85b3881a080f9313aac9a82。
- 照合と集計（R）：

      Rscript R/pca24_sigblk_check.R --selftest
      Rscript R/pca24_sigblk_decomp.R --selftest
      Rscript R/pca24_sigblk_check.R            # pca24/sigblk_run を読む → out/sigblk/check.txt、compare.tsv、blocks.tsv.gz
      Rscript R/pca24_sigblk_decomp.R           # out/sigblk/blocks.tsv.gz → decomp.tsv、decomp_log.txt、decomp_A.pdf

  pca24_sigblk_check.R：件数（1847件 × 3モデル）、本文、設定、トークンの値の和 = ll_l2r と ll_r2l（差 < 1e-3）、σ = (ll_l2r − ll_r2l)/T、4つの文に分かれるか、文のトークン数が並べ方によらないか（継ぎ目がないか）を確かめ、保存してある σ の結果（sources.tsv の σ の3行）とトークンあたりで比べ、A の両端の効果（因果 − 非因果）を新旧で並べる。文ごとの和を blocks.tsv.gz（モデル × 文章 × 並べ方 × 文の1行ずつ。各文の最初のトークン、間のトークンの前半・後半、最後のトークンに分けた和）に書く。化研で各1分ほど。

- 解析は結果を見る前に決めた（pca24_sigblk_decomp.R の冒頭に記載）：log P_dir(π)/T = Σ_文 Σ_部分 S_dir(π, 文, 部分)/T で、「両端」「先頭」「末尾」は24個の値の線形結合なので、A の両端の効果は文ごと・部分ごとの寄与の和にちょうど分かれる。表1：両端の効果を方向（l2r、r2l、σ）× 成分（A 自身のトークン、B、C、D、ほか = B+C+D、合計）に分ける。表2：先頭、末尾、先頭 − 末尾も同じく。表3：A 自身のトークンを最初のトークン、前半、後半、最後のトークンに分ける。表4：生成 LLM 別の r2l（A 自身とほか）。表5：文ごとのトークン数。r2l は文章の最後のトークンから先頭へ向かって明かすので、A が末尾なら A のトークンは右にほかの文が何もない（すべてマスクの）状態で最初に予測され、A が先頭ならほかの3文がすべて右に見えた状態で最後に予測される（l2r はその鏡像）。

照合（out/sigblk/check.txt）：3モデルとも 1847件、本文はコーパスのファイルと一致、設定も一致。トークンの値の和と ll の差は最大 9.8e-6。どの並べ方も4つの文に分かれ、文のトークン数は並べ方によらない（除いた文章 0）。保存してある結果とのトークンあたりの差（中央値）：bert 1.7e-6（float32。前の blocks 方式の結果とも同じ）、iLLaDA 5e-4（前回も同じ型の GPU）、LLaDA 6e-3（前回は A100。bfloat16 の GPU による違い）。A の両端の効果（r2l、全コーパス）は新旧で LLaDA 0.0120 (t 5.28) / 0.0121 (t 5.35)、iLLaDA 0.0173 (t 8.69) / 0.0172 (t 8.62)、bert 0.0181 / 0.0181。文章ごとの値の相関 0.996、0.999、1.000。

結果（out/sigblk/decomp_log.txt、decomp.tsv。A を両端に置くことの効果、因果 − 非因果、トークンあたり、全コーパス）：

| | A 自身のトークン | ほかの文（B+C+D） | 合計 |
|---|---|---|---|
| LLaDA r2l | −0.008 (t −2.9) | +0.020 (t 7.9) | +0.012 (t 5.3) |
| LLaDA σ | +0.011 (t 4.4) | −0.022 (t −10.0) | −0.011 (t −4.1) |
| iLLaDA r2l | −0.002 (t −0.5) | +0.019 (t 6.8) | +0.017 (t 8.7) |
| iLLaDA σ | +0.010 (t 4.6) | −0.025 (t −13.2) | −0.015 (t −5.8) |
| bert r2l | −0.027 (t −7.0) | +0.045 (t 14.3) | +0.018 (t 4.8) |
| bert σ | +0.048 (t 10.7) | −0.075 (t −17.9) | −0.027 (t −5.6) |

- σ の両端の効果はほかの文のトークンが担う：「ほか」は3モデル × 3コーパス群の9通りすべてで負（LLaDA 沙川 −0.030 (t −9.5)、私たち −0.011 (−3.5)、ChatGPT −0.016 (−2.8)；iLLaDA −0.034 (−12.0)、−0.013 (−5.3)、−0.016 (−3.0)；bert −0.091 (−15.0)、−0.059 (−9.7)、−0.040 (−3.5)）。A 自身は 0 か正（沙川では3モデルとも正、t 5.2〜10.1）。ほかの文の中では LLaDA と iLLaDA は B がいちばん強く（t −11.3、−15.0）、次が C（−8.3、−9.4）、D はほぼ0。bert は B、C、D がほぼ同じ。
- r2l だけで見ると、どの文が担うかはコーパス群で逆になる（LLaDA：私たちのコーパスでは A 自身 +0.024 (t 6.5)、ほか −0.014 (t −4.0)；沙川では A 自身 −0.032 (t −7.6)、ほか +0.043 (t 11.5)）。私たちのコーパスの A 自身の項は l2r にも同じ大きさで出る（+0.0241 と +0.0240）ので σ では消える。r2l だけで一貫するのは合計だけ。
- 先頭と末尾（σ）：私たちのコーパスでは A 自身とほかの文が先頭と末尾で大きく逆向きに分かれ（LLaDA：A 自身 先頭 +0.090、末尾 −0.090；ほか 先頭 −0.098、末尾 +0.076）、両端では打ち消す。沙川では先頭でも末尾でも「ほか」が負（LLaDA −0.036、−0.025）で A 自身は正。bert も先頭・末尾とも「ほか」が負（−0.046、−0.104）。
- 文のトークン数は、私たちのコーパスと沙川では因果と非因果でほぼ同じ。ChatGPT のコーパスは因果の文が約1トークン長い。
- 読み方：A を真ん中から両端へ動かしても、A が見える状態で予測されるほかの文の数は平均で同じ（両方向とも 3文中 1.5）。違うのは、A が両端ならほかの3文が隣り合って並び、真ん中なら A がそれを2つに分けること。したがってこの効果は「ほかの3文が A に分断されずに並ぶと、そのトークンが l2r より r2l でより高くなる（因果の文章で非因果より強い）」と言い換えられる。なぜそうなるかは未解明（次は文どうしの隣接で調べる。結果を見たあとの探索になる）。

## 単語の重なりとの比較：pca24_overlap.R（2026-12-07）

言語モデルの続く組の対比（因果の文章で、書かれた順で続く組 AB、BC、CD が隣り合う並べ方ほどありそうさが上がる）に対する、いちばん単純な別の説明は単語の繰り返し（因果の連鎖では前の文の結果が次の文に名前で出る）。言語モデルを使わず書かれた文章だけからそれを測り、言語モデルの対比のうちどれだけを説明するかを見る。新しいモデル計算はない。1コアで約10秒（自己回帰モデルの結果の読み込みを除く）。

    Rscript R/pca24_overlap.R --selftest
    Rscript R/pca24_overlap.R            # pca24/arlogp_run も読む → out/overlap/（overlap_effect.tsv、versus_lm.tsv、overlap_per_text.tsv.gz、log.txt）
    Rscript R/pca24_overlap.R --skip-ar --out DIR    # マスク言語モデルだけ（手元の確認用。終了コード 0 だが NOT COMPLETE と書く）

定義（2026-12-07 に決めた。その前に、一つの版の試し計算を同じ文章で見ている（全体 AUC 0.63、ChatGPT のコーパス 0.99）ので、この解析は探索）：文は書かれた文章を「.」「!」「?」とその後の空白一つで区切ったもの（前の論文の文（文字列として））。単語は小文字にした a–z の連なりで2文字以上、スクリプトの FUNCTION_WORDS（冠詞、前置詞、接続詞、代名詞、助動詞など）を除く。版は語形のまま（form）と、語尾を一つ削ったもの（stem：-ing、-ed、-ies → -y、s/x/z/ch/sh の後の -es、-ss でない -s。3文字以上残るときだけ）。文の組ごとに2つの単語の集合の Jaccard 指数（共通する単語の数 ÷ どちらかにある単語の数）、その「続く組の平均 − ほかの組の平均」が重なりの対比。言語モデルの続く組の対比（pca24_meanlogp.R と同じ、二次の部分ではない生の値）と比べる：それぞれの AUC、文章ごとの相関（全体、因果の文章の中、非因果の文章の中）、重なりの対比をコーパス群ごとの回帰で除いた残りの AUC、ラベルを両方（標準化）とコーパス群で説明するロジスティック回帰の z。巡回の対比（向きのある隣り合い）についても同じ比較をする。

自己テスト：単語の取り出し、語尾の削り方、4つの文への区切り、Jaccard 指数、連鎖の作り例で続く組だけが重なること、言語モデルの対比が重なりそのものなら除いた後の AUC が 0.5 付近、独立なら文章の種類の中の相関が0付近で z が大きいこと。

手元での確認（マスク言語モデルだけ、--skip-ar）：overlap_effect.tsv の md5 a706d796aacd7bf2b82c9bc9ec5ab1b8（言語モデルによらない表なので化研でも同じになるはず）。自己回帰モデルの読み込みは、LLaDA の l2r の値を log P に見立てた作りものの結果で通し、LLaDA の l2r の行と同じ数値が出ることを確かめた。

結果（マスク言語モデル、語形のまま、因果 − 非因果）：

- 重なりの対比は因果の文章で大きい：全体 AUC 0.657（t 11.8）、沙川 0.579、私たち 0.687、ChatGPT 0.987。文章を生成した大規模言語モデル別では ChatGPT 0.987、Claude 0.794 が強く、Gemini 0.572、沙川の GPT54 0.505、Gemini31 0.576 はほぼ分けない。語尾を削った版もほぼ同じ（全体 0.658）。
- 言語モデルの続く組の対比と重なりの対比は、文章の種類の中ではほとんど相関しない（LLaDA の m：因果 0.08、非因果 0.00；iLLaDA 0.08、−0.06）。重なりを除いても分ける（AUC 0.734 → 0.696、0.795 → 0.759）。ロジスティック回帰では両方が別々に効く（z：言語モデル 14.6、17.7、重なり 9.3、8.9）。
- 重なりがほとんど分けない生成元でも、言語モデルの対比は分ける：GPT54 0.712 / 0.741、Gemini31 0.729 / 0.748、私たちのコーパスの Gemini 0.691 / 0.793（LLaDA / iLLaDA）。
- ChatGPT のコーパスでは重なりがほぼ完全に分けるので、言語モデルの対比が別に持つ分は小さい（除いた後の AUC 0.591 / 0.626、z 2.9 / 2.5）。
- 巡回の対比も重なりでは説明されない（除いた後の AUC 0.723 / 0.748）。σ の対比は重なりと関係しない。

結果（自己回帰モデル、化研で実行、ℓ = log P/L、gpt2 / gpt2-medium / gpt2-large / gpt2-xl / Qwen3-4B）：

- 続く組の対比と重なりの対比の文章の種類の中の相関は小さい（因果 0.06 / 0.05 / 0.03 / 0.01 / −0.12、非因果 −0.03〜0.02）。重なりを除いても AUC 0.613 → 0.594、0.658 → 0.634、0.638 → 0.616、0.660 → 0.645、0.633 → 0.633。z（言語モデル）7.6〜10.7。
- 重なりがほとんど分けない生成元でも分ける：GPT54 0.625〜0.689、Gemini31 0.625〜0.699、私たちのコーパスの Gemini 0.534〜0.633。
- ChatGPT のコーパスでは、重なりのほかに持つ分はない（除いた後の AUC 0.499〜0.550、z −1.0〜1.2）。
- 巡回の対比は重なりを除いても AUC 0.587〜0.702（z 6.6〜14.8）。（2026-12-07 訂正：前は語尾を削った版の行を引いて 0.588〜0.700 と書いていた。修正表 R2）

## 古い表を残さない仕組み：paper/run_step.R、paper/check_fresh.R（2026-12-07）

論文が読む出力の表が、それを作ったスクリプトやデータより古くなっていないかを、人や Claude の記憶に頼らず md5 で確かめる。

- 手順の一覧は paper/steps.tsv（手順名、スクリプト、引数、入力、出力、前提となる手順）。入力の `@sources:<行名>` は sources.tsv のその行の入力ファイル、`@meta` は build_meta() が読むコーパスのファイル。
- 解析は `Rscript paper/run_step.R <手順名>`（`all` で全部、`stale` で FRESH でない手順だけを steps.tsv の順に、`--list` で一覧。`stale` は手順ごとに状態を調べ直すので、上流を走らせ直して古くなった手順も走る）で走らせる。終わると out/STAMPS/<手順名>.tsv に、スクリプト（source で読み込むものもたどる）、入力、出力の md5 と、日時、計算機、git のコミット、R の版を書く。失敗した手順は記録を書かない。前提の手順が新しくなければ走らない（`--force` で走らせる）。
- `Rscript paper/check_fresh.R` が全手順を記録と比べ、FRESH / STALE（理由つき：スクリプトが変わった、入力が変わった・増えた、出力が記録と違う＝ラッパーを通さずに走らせたか手で書き換えた、前提の手順が新しくない）/ NO STAMP / UNCHECKED（記録したファイルがこの計算機にない）を出す。out/ と paper/ の未コミットのファイルも出す。STALE か NO STAMP があれば終了コード 1。.gz のファイルは中身で比べる（gzip の頭の時刻で違って見えないように）。
- 自己テスト（`Rscript paper/check_fresh.R --selftest`）：一時的な小さな木で、記録なし → 実行後 FRESH、source で読むスクリプトの変更で STALE と下流への伝わり、上流の再実行で下流の入力の変化、入力の変更・追加、出力の手での書き換え、余分な出力、gz の書き直し、`stale` が古い手順とその下流だけを走らせ、2回目は何も走らせないこと、失敗した実行で記録が残ること。

最初の一回は化研で全手順を走らせ直して記録を作る（10〜15分ほど）。表（.tsv）の md5 が今のコミットと同じなら、再現の確認にもなる（PDF と log.txt は時刻が入るので変わる）。

最初の一回でわかったこと（2026-12-07）：

- steps.tsv の pca の出力を `out/sigma_*/` と書いたため out/sigma_direction/ と out/sigma_l2r_r2l/ まで pca の出力に数え、sigma_direction の実行で pca が STALE になった。pca の出力は sources.tsv の行の名前のフォルダだけ（`@pca_rows`）にし、2つの手順が同じファイルを出力にしたら check_fresh.R が止まるようにした。
- sigma_direction の表が、前に計算ノード（cs08）で作ったものとログインノード（fe1）で作ったもので、15桁目と生成元の行の順だけ違った（行列の計算の最後の桁と、ロケールの並べ方の違い）。全スクリプト共通の write_tsv（pca24_sigma_direction.R）で数値を有効数字10桁に丸め、生成元と入力ファイルの並べ方をバイト順に固定した（pca24_run.R の source_files、pca24_sigma_direction.R、pca24_sigma_l2r_r2l.R、pca24_sigblk_decomp.R。round_df は pca24_sigma_direction.R に移した）。meanlogp の表9つと単語の重なりの表は手元で md5 が変わらないことを確かめた。cyclic_dirs の表は丸めで md5 が変わる（手元 cyclic_by_direction.tsv 1f9deaa3456ba3551b2535b737bb8844、mean_vs_l2r.tsv ac302fc5ed29c16947756b5b9878c9e6）。
- pca24_cyclic.R だけは自分の write_tsv で書いていて丸めていなかったので、同じ丸めを入れた（2026-12-07、数値のマクロを作るときに全部の表の桁を調べて見つけた）。
- 作り直した表が前のコミットと数値で同じかは `Rscript paper/compare_tables.R [--show] <表…>` で確かめる（SAME、ORDER = 並び順だけ、DIGITS = 差が列の最大の大きさの 1e-8 倍以内、CHANGED。行は数値でない列で対応させる）。差を列の最大の大きさで測るのは、0 になるべき値（Δ の対称な成分の分散、中心化した量の平均）は 1e-32 程度の丸めの雑音しか持たず、その値どうしの相対差は意味がないため（最初は値ごとの相対差で測り、delta の variance.tsv を CHANGED と出していた）。`--show` は基準を超えた数値を、行・列・前の値・新しい値で全部出す（引用した古い値を探して直すため）。
- 丸めと並べ方を直して全部を走らせ直すと（化研 fe1）、交差検証の AUC（pca24_sigma_direction.R の isotypic.tsv と sym_anti.tsv、最大 0.006）とブートストラップの区間（pca24_cyclic.R の cyclic_contrast.tsv、最大 0.004）だけが本当に変わった。原因は、分割と再標本が行の位置で決まり（seed は固定）、行の順が入力ファイルの並べ方で変わっていたこと。2つのスクリプトとも、読み込んだ直後に文章を「コーパス|種類|番号」のバイト順に並べるようにした（pca24_cyclic_dirs.R と pca24_meanlogp.R はもともとそうしていた）。手元で、pca24_run.R で3行（sigma_LLaDA、delta_l2r_LLaDA、delta2A_gpt2）の出力を作り、vectors.tsv.gz の行をかき混ぜた写しと元とで2つのスクリプトの表12個がすべてバイト単位で一致することを確かめた（直す前の pca24_cyclic.R では cyclic_contrast.tsv が違った）。

## 数値のマクロ：paper/make_numbers.R（2026-12-07）

論文の数は打ち込まず、出力の表から名前で読む。paper/numbers_spec.tsv に1つの数につき1行（名前、表、行の選び方（R の式）、列、まとめ方（なし＝ちょうど1行、または min(x)、sum(x < 0) などの式）、書式（%.3f、%+.3f、%d、sciN）、成り立つべき条件、その数を使う主張の番号）。本文の LaTeX とあらすじ（paper/outline.md）では `\V{名前}` と書く。

    Rscript paper/make_numbers.R --selftest
    Rscript paper/make_numbers.R              # → paper/numbers.tex、numbers_values.tsv、claims_fp.tsv、outline_values.md
    Rscript paper/make_numbers.R --check      # 書いてあるものが今の表と仕様から作るものと同じか（違えば終了コード 1）

- 書く前に全部の行を確かめる：表と列があるか、選んだ行の数（まとめ方がなければちょうど1行）、NA でないか、書式、名前の重複。条件（例「9通りすべて負」は `v == length(x)`、ほかの数との比較は `V("名前")`）が崩れたら何も書かずに止まる。
- 読む表を出力に持つ手順が check_fresh.R で STALE か NO STAMP なら止まる（--allow-stale で書くが numbers.tex の \numbersstatus が STALE になる。ページの下に出す予定）。
- あらすじの検査：使われている名前がすべて定義されているか、主張 Cn の行で使う名前の仕様に Cn が書いてあるか、仕様にある主張の番号があらすじにあるか。
- claims_fp.tsv は主張ごとに、その主張の数を表示する桁で並べたものの md5 の先頭8文字（指紋）。表示する桁が変わったときだけ変わる。本文の段落の `% claim: C16 @指紋` と比べる検査をこれから作る。
- outline_values.md は outline.md の `\V{名前}` を今の値に置き換えたもの（手で直さない）。

最初の仕様は 207 個（あらすじの値の列の数すべてと、言葉を支える条件の数）。作るときに見つかった引用の誤り2つは修正表 R2。

## 分け方の恒等式（主張 C1、C2）：pca24_identities.R（2026-12-07）

    Rscript R/pca24_identities.R --selftest
    Rscript paper/run_step.R identities       # → out/identities/（identities.tsv、log.txt）。前提は pca の手順（delta_l2r の PCA の入力を読む）

1. 代数（データなし）：反転の行列 R、S = (I + R)/2、A = (I − R)/2、48次元 (ℓ_l2r, ℓ_r2l) の2つの半分を入れ替える E から、4つの部分の射影 (I+E)/2·S、(I+E)/2·A、(I−E)/2·S、(I−E)/2·A を作り、跡が12、対称、2乗しても同じ、互いの積が0、和が単位行列であることを確かめる。(ℓ_l2r, ℓ_r2l) → (Δ_l2r, Δ_r2l) の写像（両方の半分に 2A）は階数24で、2つの対称な部分の上で0（どの Δ からも m^s、σ^s は決まらない）。
2. データ：3つの MLM の各1847件（sources.tsv の σ の行と同じ保存値、extract_dirs で読む、トークンあたり）で、48個の値を4つの部分から組み直した誤差、4つの部分の48次元での内積、Δ_l2r − 2ℓ_l2r^a、m^a − (Δ_l2r + Δ_r2l)/4、σ^a − (Δ_l2r − Δ_r2l)/2、Δ_l2r と delta_l2r の行の PCA の入力（pca24_run.R が前の論文のやり方で同じファイルから計算した MLM の Δ_block）の差を、文章ごとに比べる。

自己テスト：代数がすべて成り立つこと、作りものの値で全部通ること、PCA の入力に 1e-6 の誤りを入れると見つかること、文章が欠けると止まること、反転の対応を一か所入れ替えると射影が成り立たなくなること（式が実装の言い換えではないことの確認）。

手元での結果（31項目すべて成り立つ）：組み直しの誤差の最大 1e-15、内積の最大 2e-18、m^a と σ^a の差の最大 4e-16、Δ_l2r と PCA の入力の差の最大 5e-11（PCA の入力は有効数字10桁）。数値のマクロは id.* の10個（主張 C1、C2）。

## 論文の検査と組版：check_paper.R、stamp.R、build.R（2026-12-07）

本文は paper/main.tex と節ごとの paper/sec_*.tex（abstract、intro、methods、results、discussion、limitations）。今はひな形（節の見出しと、あらすじの主張の番号のコメントだけ）。

段落の印（TeX のコメント、paper/paper_lib.R の冒頭に説明）：

    % claim: C16 @3f9a1b2c        この段落は主張 C16 を述べる。@ は C16 の数を表示する桁で並べたものの指紋（paper/claims_fp.tsv）
    % claim: C9 @9f580d0b, C10 @d4bb51ff
    % claim: -                    主張を述べない段落（つなぎ）
    % src: R/pca24_meanlogp.R adjacency_per_text @a1b2c3d4
                                  Methods の段落が書き起こしたコード（pca24/ からのパスと関数。- はファイル全体）。@ はその関数の本文の md5 の先頭8文字
    % src: -                      コードによらない Methods の段落

    Rscript paper/check_paper.R [--final]     # 検査を全部（下の1〜10）。誤りがあれば終了コード 1
    Rscript paper/stamp.R sec_results.tex:42 --note "読み直した"   # 読み直したあとに印を付け替え、paper/revisions.md に記録
    Rscript paper/stamp.R --claim C16          # C16 の印のある段落を全部
    Rscript paper/stamp.R --new                # 指紋や md5 がまだない印だけ（書いたばかりの段落。記録しない）
    Rscript paper/build.R [--final]            # 数値のマクロ → 検査 → LaTeX（paper/build/main.pdf）

check_paper.R の検査：(1) 用語集、(2) 使わない言い方（outline.md、revisions.md、sec_*.tex）、(3) 古い表（check_fresh.R）、(4) 数値のマクロが今の表と仕様のとおりか（make_numbers.R --check）、(5) sec_*.tex の `\V{名前}` が定義されているか、(6) 打ち込んだ数（paper/allowed_numbers.tsv の型と理由に当たるもの、数式の中の整数は許す）、(7) 文のある段落に % claim: があるか、主張があらすじにあるか、指紋が今の値のものか、段落の `\V{名前}` がその段落の主張のものか、(8) sec_methods.tex の段落に % src: があるか、ファイルと関数があるか、md5 が今のものか、(9) どの段落も述べていない主張（ふだんは NOTE、--final では誤り）。(10) 段落の設計（2026-12-08）：outline.md の「## 段落の設計」の表に、段落を書く順に、名前・主張・話題・その段落で初めて出す言葉を並べる。本文の段落には `% para: 名前` を付ける。検査は、段落が表の順に並んでいるか（ファイルは main.tex が読む順）、段落の % claim: が表の主張と同じか、表の「初めて出す言葉」が表のそれより前の段落に出ていないか、その段落には出ているかを見る。言葉は大文字小文字を区別せず、複数形の s も同じとみなす。`$...$` で書いた記号は LaTeX のまま区別して探す。見出しは数えない。まだ書いていない表の段落は NOTE（--final では誤り）。きっかけは、先頭空白の話を、それを扱う段落（settings）より前の段落（proc）に書いてしまったこと。表の話題と言葉を先に了承してもらい、本文がそこから外れたら検査が止める。本文の言葉と記号を表に合わせて直すときは、表も同時に直す。

build.R はページの下に「commit（+ は未コミットの変更あり）/ numbers fresh か STALE / checks passed か FAILED / 日付」を印刷する（paper/build_info.tex、コミットしない）。--final は、古い表、検査の誤り、本文のない主張、未コミットの変更のどれかがあれば LaTeX の前で止まる。latexmk がない計算機では build_info.tex だけ書く（Overleaf で組む）。

手元で、写しの木に試しの段落を入れて、印なし → 誤り、stamp --new → 通る、指紋を古くする → 誤り、stamp で付け替え → revisions.md に記録 → 通る、打ち込んだ数 → 誤り、を確かめた（モデル名の gpt2 などの数字は allowed_numbers.tsv に名前として入れた）。

## Overleaf との同期：paper/sync_overleaf.sh（2026-12-07）

Overleaf のプロジェクトは GitHub の tagtag/LLM_paper_2（private、Overleaf の GitHub 同期で作ったもの）とつながっている。このリポジトリが正本で、LLM_paper_2 には LaTeX 一式（main.tex、sec_*.tex、refs.bib、fig/、と生成物の numbers.tex、build_info.tex）だけを送る。sigma-order の歴史や R、出力の表は送らない。化研の clone は ~/LLM2/LLM_paper_2（$OVERLEAF_DIR で変えられる）。Overleaf は自動では同期しないので、送ったあとは Overleaf の Integrations → GitHub で GitHub からの変更を取り込み、Overleaf で直したら同じ画面の Push Overleaf changes to GitHub で GitHub に上げてから fetch する。

    bash paper/sync_overleaf.sh status          # pca24/paper と GitHub の違い、最後に送ったもの、そのあとの Overleaf のコミット
    bash paper/sync_overleaf.sh send [--first]  # 数値のマクロと検査（build.R）→ clone に写す → "pca24 <commit>: <件名>" でコミット → push
    bash paper/sync_overleaf.sh fetch           # 最後に送ったあとの Overleaf の直しを pca24/paper 用のパッチに（/tmp/overleaf_edits.patch）

send が止まるとき：pca24/paper に未コミットの変更がある、数値のマクロか表が新しくない（make_numbers.R --check）、最後に送ったあとに Overleaf の直しが GitHub にあって、まだ取り込んでいない、Overleaf で生成物（numbers.tex、build_info.tex）が直された、clone に変更がある。最初の1回は --first（Overleaf の最初の main.tex を置き換える）。取り込んだことは、fetch が示すコミットのメッセージの「overleaf <GitHub のコミット>」で send に伝わる（取り込んだあとさらに直しても送れる）。Overleaf での直しは、パッチを当てて check_paper.R を通し（段落の印、\V{名前}）、コミットしてから送る。

手元で、偽の GitHub（bare リポジトリ）と Overleaf 役の clone で確かめた：--first なしは止まる → --first で9ファイル → Overleaf 役が sec_intro.tex に段落を足して push → send は止まる → fetch のパッチを当てる → check_paper.R が印のない段落を出す → 印を付けて「overleaf <コミット>」でコミット → send が Overleaf のコミットの上に送れる → Overleaf 役が numbers.tex を直すと send は止まり、fetch はパッチから外して警告する。

## ファイル

    pca24/
      README.md            この説明
      sources.tsv          PCA の行の一覧
      blkord_perms.patch   block_order_pll.py に "perms" を保存させる1行のパッチ
      submit_pca24.sh      PCA のジョブを投げる
      submit_delta1.sh     ① の再計算（check / smoke / plan / submit / status / requeue / final）
      pbs/pca24_job.sh     PCA のジョブ（final では照合のあと PCA）
      pbs/delta1_job.sh    化研での再計算の作業者のジョブ
      pbs/delta1_smoke.sh  化研の CPU での速さの測定
      runpod/              RunPod での再計算（make_bundle.sh、rented_run_delta1.sh、
                           start_delta1.sh、status_delta1.sh、README_runpod.txt、
                           send_delta1.sh.in、pod_setup_delta1.sh）
      R/pca24_run.R        読み込み、PCA、図、表（--selftest、--summary）
      R/pca24_check_delta1.R  再計算した ① と保存してある ① の比較
      R/pca24_cyclic.R     Δ の PC4 と巡回の型の対比（設定①・②-A・②-B の比較を含む）
      R/pca24_cyclic_dirs.R  巡回の対比を log P_l2r、log P_r2l、σ、2方向の平均で比べる
      R/pca24_meanlogp.R   2方向の平均の log P の成分（向きによらない部分）と向きを問わない隣接
      arlogp/              自己回帰モデルの log P の再計算（RunPod）：blkord_logp.patch、make_bundle.sh、
                           rented_run_arlogp.sh、start_arlogp.sh、status_arlogp.sh、README_runpod.txt、
                           send_arlogp.sh.in、pod_setup_arlogp.sh
      R/pca24_arlogp.R     その照合と、log P の成分（向きによらない部分）と向きを問わない隣接
      R/pca24_sigma_direction.R  因果・非因果を分ける成分の分解（S_4 の成分、対称・反対称、
                           コーパス間の持ち越し、文ごとの両端の効果）
      R/pca24_sigma_l2r_r2l.R  文ごとの位置の効果を log P_l2r と log P_r2l に分ける
      sigblk/              トークンごとの σ の再計算（RunPod）：sigfb_tokens.patch（block_sigma_fb.py に
                           --save-tokens を足すパッチ）、make_bundle.sh、rented_run_sigblk.sh、
                           start_sigblk.sh、status_sigblk.sh、README_runpod.txt、send_sigblk.sh.in、
                           pod_setup_sigblk.sh
      R/pca24_sigblk_check.R   再計算の照合と、文ごとの和の表 blocks.tsv.gz
      R/pca24_sigblk_decomp.R  A の両端の効果を文ごと・部分ごとの寄与に分ける
      R/pca24_overlap.R    文どうしの単語の重なり（言語モデルを使わない対照）と、言語モデルの対比との比較
      R/pca24_identities.R 分け方の恒等式（主張 C1、C2）を代数と保存値で確かめる
      paper/               論文の準備：glossary.md（用語集）、outline.md（あらすじ：主張と根拠の対応表）、revisions.md（修正表：再計算ごとに変わった数値と引用の直し）、numbers_spec.tsv・make_numbers.R（数値のマクロ。作るもの numbers.tex、numbers_values.tsv、claims_fp.tsv、outline_values.md）、main.tex・sec_*.tex（本文のひな形）、allowed_numbers.tsv（打ち込んでよい数の型と理由）、paper_lib.R・check_paper.R・stamp.R・build.R（段落の印、検査、印の付け替え、組版）、sync_overleaf.sh（Overleaf との同期）、compare_tables.R（作り直した表と前のコミットの表の比較）、
                           check_glossary.R（用語集そのものの検査）、check_terms.R（使わない言い方の検査）、
                           steps.tsv・fresh_lib.R・run_step.R・check_fresh.R（古い表を残さない仕組み）
      out/STAMPS/          run_step.R が書く、手順ごとの実行の記録
