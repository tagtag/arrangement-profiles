# あらすじ：主張と根拠の対応表（並べ方のプロファイルの論文、pca24）

下書き 2026-12-07。言葉は paper/glossary.md に従う。

- 「値」の列は数の名前 `\V{名前}` で書く（paper/numbers_spec.tsv に、読む表・行・列・桁数・成り立つべき条件・主張の番号）。今の値を入れたものは paper/outline_values.md（paper/make_numbers.R が作る。手で直さない）。本文の LaTeX でも同じ `\V{名前}` を使う。
- 「事前/探索」の列：事前 = 結果を見る前に手順と対比を決めた解析。探索 = 結果を見てから選んだ解析。照合 = 再計算と保存値の一致の確認。数学 = 式で決まること。文献 = 引用で支えること。
- 根拠のファイル名は pca24/ からの相対パス。スクリプトはすべて pca24/R/。
- 本文の英語の段落には `% claim: C3` の形で主張の番号を付ける。

## 論文の順

| 節 | 内容 | 主張 |
| --- | --- | --- |
| 要旨 | 題：What the block-level entropy production of language models leaves out: the reversal-symmetric part of arrangement profiles（2026-12-14 決定）。1段落、数は入れない、250語以内（Neurocomputing、2026-12-16）：沙川のブロック単位のエントロピー生成、σ と同じく値の一部しか使わない、24通りの並べ方のプロファイルと4つの部分、反対称な部分だけを使う（対称な部分は frenesy にあたる）、巡回の対比、対称な部分もほぼ同じくらい分ける、特有ではない、単語の重なりの対照 | C1、C4、C6、C16、C24、D1、D2、D4、D5 |
| 1 序論 | 沙川のブロック単位のエントロピー生成は因果の文章で大きい傾向。前の論文：分けることは先頭空白に左右され、σ はゼロを持つが弱くしか分けず、分けることはエントロピー生成の証拠にならない。どちらもモデルが与える値の一部しか使わない（先行研究の並べ替えも1つの並べ方と比べる）。24通りの値を並べ方のプロファイルとして全部使い、マスクを外す順序の入れ替えと逆順で4つの部分に分ける。frenesy との対応。結果の予告と節の順 | C1–C4、D2、D4、D5 の予告（M1、M2、M4 の数を使う） |
| 2 方法 | コーパスと、文章を生成した大規模言語モデル（2.1）。文章の解析に使ったモデル、トークン化の設定 ①、②-A、②-B、対数確率（2.2）。ℓ、ℓ_ω、m、Δ_ω、σ と4つの部分（2.3）。S_4 の成分と一次の対比（2.4）。PCA（2.5）。巡回の対比、隣り合うことの効果、A を両端に置く効果、文ごとの寄与、単語の重なり（2.6）。統計と、事前に決めた解析と探索の区別（2.7） | C1–C3、M1–M7、C14a、C22 |
| 3.1 | Δ_block の PCA：第4主成分が巡回の型。巡回の対比はトークン化の設定に左右されない | C5–C7 |
| 3.2 | どの S_4 の成分が分けているか：Δ_block は二次、σ は24通りの平均と一次 | C8 |
| 3.3 | 巡回の対比と、書かれた順への近さ（The cyclic contrast and closeness to the written order、label sec:res-dirs）。3.3.1 2つのマスクを外す順序での巡回の対比（The cyclic contrast in the two unmasking orders、sec:res-dirs-cyc）：res.dir、表6、res.spca、res.mean。巡回の対比は2つの順序の両方にあり、σ では打ち消し合う。σ の PCA にも巡回の型は大きくは出ない。3.3.2 書かれた順への近さ（Closeness to the written order、sec:res-dirs-c11）：res.c11。m^a の一次の係数 c_11（書かれた順に近い並べ方ほど確からしい傾き）も因果の文章で大きい | C9、C9a、C10、C10a |
| 3.4 | σ の逆順に対して対称な部分と反対称な部分（The reversal-symmetric and reversal-antisymmetric parts of σ、label sec:res-ends）。3.4.1 コーパス群をまたいで分けるか（Separation across corpus groups、sec:res-sigma-ho）：res.ho、表7。3.4.2 B、C、D が A で分けられること（Sentences B, C and D split by A、sec:res-sigma-split）：res.ends、表8、res.dir3、res.tok、表9。A を両端に置く効果の中身は、B、C、D が A で分けられるかどうか。LLaDA と iLLaDA では右から組み立てる側から来る | C11–C14 |
| 3.5 | m の逆順に対して対称な部分（The reversal-symmetric part of m、label sec:res-msym）。3.5.1 コーパス群をまたいで分けるか（Separation across corpus groups、sec:res-m-ho）：res.m.ho、表10。3.5.2 続く文が隣り合うこと（Consecutive sentences kept adjacent、sec:res-m-adj）：res.adj、表11、res.adj.split、res.adj.dir | C15–C18 |
| 3.6 | 自己回帰モデルの ℓ の逆順に対して対称な部分（The reversal-symmetric part of ℓ in the autoregressive models、label sec:res-ar）。3.6.1 コーパス群をまたいで分けるか（Separation across corpus groups、sec:res-ar-ho）：res.ar.ho、表12。3.6.2 続く文が隣り合うこと（Consecutive sentences kept adjacent、sec:res-ar-adj）：res.ar.adj、表13 | C19–C21 |
| 3.7 | bert-base-uncased（label sec:res-bert）：res.bert の1段落。m の順序に関わる部分は弱く、σ の B、C、D が A で分けられる効果は最大 | C23 |
| 3.8 | 単語の重なり（Word overlap between sentences、label sec:res-ov）：res.ov、表14、res.ov.lm、res.ov.chatgpt。κ_ov も κ と同じ形なので、κ が単語の繰り返しかを確かめる（言語モデルを使わない対照） | C24–C28 |
| 4 議論 | Δ_block から作る量はどれも反対称な部分だけを使い、対称な部分の2つの効果は原理的に現れない。確率熱力学との対応（frenesy）。因果の文章を分けることはエントロピー生成が使う部分に特有ではない。A を両端に置く効果の中身。単語の重なりの対照。トークン化の設定と巡回の対比。先行研究の1回の並べ替えの量は一次と二次の成分の混ざったもの | C4、D1–D7 |
| 5 限界 | 4文だけ、大規模言語モデルが生成した文章だけ、探索で見つけた効果は新しい文章で確かめる必要、仕組みが分かっていない2つのこと、単語の重なりの対照の範囲 | L1–L4、L6、L7（L5 は外した。方法 2.2 にある） |
| 6 結論 | 4つの部分への分け方。Δ_block は反対称な部分だけを使う。対称な部分も因果の文章を分け、分けることはエントロピー生成が使う部分に特有ではない。1つの並べ方とだけ比べる量は位置と隣り合いの効果を混ぜる。言語モデルを使わない対照を並べて示すべき | C1、C2、D1〜D5 から（新しい主張はない。2026-12-14 に足した） |
| 結論の後の節 | Elsevier の投稿案内の見出しと順（2026-12-16）：CRediT authorship contribution statement、Declaration of competing interest、Funding、Data availability、Declaration of generative AI and AI-assisted technologies in the manuscript preparation process、Acknowledgements。番号のない節で、結論と付録 A の間（2026-12-15 決定）。arXiv の名前入りの版（main.tex）と共通 | − |
| Neurocomputing の版 | main_neuro.tex：Elsevier の elsarticle のクラス（版 3.3、手を加えずに同梱）で、main.tex と同じ節を同じ順に読む。10pt で本文の幅は main.tex と同じ（表がそのまま収まる）。表題のページに所属の住所、責任著者のメール、キーワード7つ。参考文献の様式は elsarticle-harv。2026-12-16 | − |
| 結論の後の節（匿名の版） | TMLR の投稿用の main_tmlr.tex では sec_backmatter_anon.tex を読む：AI の使い方と Data availability だけ（著者の貢献、謝辞、研究資金、利益相反は OpenReview のフォームで申告）。2026-12-16 | − |
| 付録 A | 単語の重なりで除いた機能語の一覧 | − |

## 2. 方法と定義（数学の主張）

| 番号 | 主張 | 根拠 | 値 | 事前/探索 | 状態 |
| --- | --- | --- | --- | --- | --- |
| C1 | MLM の48個の値（ℓ_l2r と ℓ_r2l の24通り）は、マスクを外す順序の入れ替えで m と σ に分かれ、それぞれが逆順に対して対称な部分と反対称な部分に分かれる。4つの部分 m^s、m^a、σ^s、σ^a はそれぞれ12次元で、過不足がない | `pca24_identities.R` → `out/identities/identities.tsv`（代数と、3つの MLM の保存値） | 4つの部分の次元 \V{id.dim}（それぞれ）；行列の計算のずれ（対称、2乗しても同じ、互いの積が0、和が単位行列）の最大 \V{id.algebra.dev}；3つの MLM の \V{id.n.texts} 件で、48個の値を4つの部分から組み直した誤差の最大 \V{id.recon.max}、部分どうしの内積の最大 \V{id.inner.max} | 数学 |  |
| C2 | Δ_ω = 2 ℓ_ω^a。したがって m^a = (Δ_l2r + Δ_r2l)/4、σ^a = (Δ_l2r − Δ_r2l)/2 で、m^s と σ^s はどの Δ_ω からも決まらない。MLM の Δ_block は Δ_l2r | `pca24_identities.R` → `out/identities/identities.tsv`（代数と、3つの MLM の保存値） | (ℓ_l2r, ℓ_r2l) から (Δ_l2r, Δ_r2l) への写像の階数 \V{id.rank}、対称な部分での値 \V{id.kernel.dev}；m^a と (Δ_l2r + Δ_r2l)/4 の差の最大 \V{id.ma.max}、σ^a と (Δ_l2r − Δ_r2l)/2 の差の最大 \V{id.sa.max}（\V{id.n.texts} 件 × 3モデル）；Δ_l2r と、前の論文のやり方で計算した MLM の Δ_block（PCA の入力、有効数字10桁）の差の最大 \V{id.delta.pca.max} | 数学 |  |
| C3 | 自己回帰モデルでは、ℓ の24次元が ℓ^s と ℓ^a = Δ_block/2 に分かれ、沙川のブロック単位のエントロピー生成（書かれた順の L Δ_block）は ℓ^a だけを使う | 式。前の論文の Δ_block の定義 | — | 数学 | |
| M1 | コーパスは前の論文と同じ1847件（沙川のコーパス1000件、私たちのコーパス688件、ChatGPT のコーパス159件） | 前の論文；`pca24_run.R` の読み込みの log（`out/*/log.txt` の件数） | \V{n.texts}（沙川 \V{n.sagawa}、私たち \V{n.ours}、ChatGPT \V{n.chatgpt}；因果 \V{n.causal}、非因果 \V{n.noncausal}）；沙川の各コーパスは因果・非因果 \V{n.sagawa.per} 件ずつ；私たちのコーパスは連鎖 \V{n.ours.causal}・空グラフ \V{n.ours.noncausal}（Claude \V{n.ours.claude}、Gemini \V{n.ours.gemini}）；ChatGPT のコーパスは連鎖 \V{n.chatgpt.causal}・空グラフ \V{n.chatgpt.noncausal} | 照合 |  |
| M2 | 自己回帰モデル5つの ℓ は ① で計算し直した（`block_order_pll.py` に Δ と log P を保存するパッチ） | `pca24/blkord_perms.patch`、`pca24/arlogp/blkord_logp.patch`；`pca24_arlogp.R` → `out/arlogp/compare.tsv` | \V{n.texts}件 × \V{ar.n.models} | 照合 |  |
| M3 | MLM 3つの ℓ_l2r、ℓ_r2l は、前の論文の σ の計算（`block_sigma_fb.py`、① と同じく先頭空白を付ける、2-S；LLaDA と iLLaDA は bfloat16、bert-base は float32）で保存した値を使う | `sources.tsv` の sigma_* の行；走らせたコード `correction/data/runpod_prefix/code/`（LLaDA）、`correction/data/runpod_illada/code/`（iLLaDA）；bert-base の精度は前の論文と、文ごとの寄与の計算し直し（float32）とのずれ（トークンあたり中央値 1.7e-6）；`pca24_sigma_l2r_r2l.R` の照合（σ との差 ≤ 5e-11） | — | 照合 | |
| M4 | 文ごとの寄与は、トークンの対数確率を保存させて計算し直した（`block_sigma_fb.py` に --save-tokens のパッチ） | `pca24/sigblk/sigfb_tokens.patch`；`pca24_sigblk_check.R` → `out/sigblk/check.txt` | \V{n.texts}件 × \V{blk.n.models} | 照合 |  |
| C14a | トークンごとに計算し直した値は保存値と一致し、A を両端に置く効果も再現する | `pca24_sigblk_check.R` → `out/sigblk/check.txt`、`compare.tsv` | ℓ_l2r の差の中央値 bert-base \V{blk.l2r.median.bert}、iLLaDA \V{blk.l2r.median.illada}、LLaDA \V{blk.l2r.median.llada}；文章ごとの相関 \V{blk.endsA.cor.min}〜\V{blk.endsA.cor.max} | 照合 |  |
| C22 | 計算し直した log P から求めた Δ_block は、前の論文の計算が ① で保存した値と一致する（方法 2.2、ar.ab） | `pca24_arlogp.R` → `out/arlogp/compare.tsv`；`pca24_check_delta1.R` → `out/check_delta1.txt` | トークンあたりの差の絶対値の中央値 \V{acmp.median.min}〜\V{acmp.median.max}（巡回の対比の AUC の差の最大 \V{acmp.cyc.maxdiff} は本文には書かない） | 照合 |  |
| M5 | 自己回帰モデル5つの ②-A、②-B の Δ_block は計算し直さず、前の論文の計算（`block_order_pll.py`；②-A は 2-T、②-B は 2-S、どちらも先頭空白なし）で保存した24通りの値を使う。私たちのコーパスと ChatGPT のコーパスだけで、Qwen3-4B の ②-B だけは7つのコーパス。保存してあるのは Δ_block だけなので、②-A、②-B は Δ_block の解析にだけ使う。MLM は ① だけ（bert-base のトークン化は、先頭空白にも 2-T、2-S にもよらない） | `sources.tsv` の delta2A_*、delta2B_* の行；`pca24_run.R` の読み込みの log（`out/delta2*/log.txt`：prefix_space FALSE、rearrange blocks（②-A）・text（②-B））；`correction/data/runpod_ab/code/`（走らせたコード：block_order_pll.py は GitHub の版に perms を保存する1行を足したもの、rented_run_delta_ab.sh は float32、cuda、SIGMA_PREFIX_SPACE=0、--rearrange blocks / text。17ファイルすべて `MD5SUMS_runpod_code.txt` と一致）；bert-base は前の論文 | \V{set.n.texts}件 × \V{set.n.models}（Qwen3-4B の ②-B は \V{set.n.2B.qwen}件） | 照合 |  |
| M6 | 統計：LDA の交差検証の AUC（\V{st.folds}分割 × \V{st.reps}回）、コーパス群をまたぐ当てはめ（片側 Wilcoxon）、Welch の t 検定、層別ブートストラップ（\V{st.boot.B}回）。AUC と前の論文の r の関係 r = 2 AUC − 1 | `pca24_sigma_direction.R`（lda_cv_auc、detail_rows）、`pca24_cyclic_dirs.R`（boot_auc）；設定の数は各スクリプトの log.txt（`out/sigma_direction/`、`out/meanlogp/`、`out/arlogp/`、`out/cyclic/`、`out/cyclic_dirs/`） | 分割 \V{st.folds}、繰り返し \V{st.reps}、ブートストラップ \V{st.boot.B}（どのスクリプトの log でも同じ） | — | |
| M7 | 事前に決めた解析と探索の区別（各主張の「事前/探索」の列のとおり） | 各スクリプトの冒頭の記述と作業の日付 | — | — | 方法（2.7）で一覧を書き、結果でも各結果に事前・探索を付ける（2026-12-09） |

## 3. 結果

### 3.1 Δ_block の PCA と巡回の対比

| 番号 | 主張 | 根拠 | 値 | 事前/探索 | 状態 |
| --- | --- | --- | --- | --- | --- |
| C5 | Δ_block の PCA で、第4主成分の負荷量は巡回の型になる。例外は ②-B の gpt2、gpt2-medium、gpt2-large（巡回の型は PC\V{pc4.best.2B} に出る）と、bert-base の Δ_l2r（PC\V{pc4.best.bert} に出る） | `pca24_run.R` → out/<行>/；`pca24_cyclic.R` → `out/cyclic/pc4.tsv` | 相関 \V{pc4.cor.min}〜\V{pc4.cor.max}；例外 \V{pc4.cor.bert}、\V{pc4.cor.2B.min}〜\V{pc4.cor.2B.max}；例外で巡回の型が出る主成分との相関 ②-B \V{pc4.best.2B.cor.min}〜\V{pc4.best.2B.cor.max}、bert-base \V{pc4.best.bert.cor} | 探索 |  |
| C6 | 巡回の対比は因果の文章と非因果の文章を分ける（① の全コーパス） | `pca24_cyclic.R` → `out/cyclic/cyclic_contrast.tsv` | AUC gpt2 \V{cyc.auc.gpt2}、gpt2-medium \V{cyc.auc.gpt2-medium}、gpt2-large \V{cyc.auc.gpt2-large}、gpt2-xl \V{cyc.auc.gpt2-xl}、Qwen3-4B \V{cyc.auc.Qwen3-4B}、LLaDA \V{cyc.auc.LLaDA}、iLLaDA \V{cyc.auc.iLLaDA}、bert-base \V{cyc.auc.bert}；自己回帰モデル \V{cyc.auc.ar.min}〜\V{cyc.auc.ar.max}；95% 区間（表3、\V{cyc.lo.gpt2} など）の下端は最小でも \V{cyc.lo.min}（bert-base） | 探索（PCA から見つけ、形を固定してから全モデルで求めた） |  |
| C7 | 巡回の対比の AUC は、トークン化の設定 ①、②-A、②-B でほとんど変わらない（95% 区間の幅より小さい）。前の論文の書かれた順の中央順位は ②-A で大きく変わる | `pca24_cyclic.R` → `out/cyclic/settings.tsv`、`settings_spread.tsv` | 差の最大 \V{set.spread.max}（Qwen3-4B、ChatGPT のコーパス）；差 ÷ 95% 区間の半分の幅（モデル・コーパス群ごと、最大）\V{set.spread.over.halfwidth}；中央順位の非因果の中央値 − 0.5：②-A \V{set.mid.2A.min}〜\V{set.mid.2A.max}、① \V{set.mid.1.min}〜\V{set.mid.1.max} | 探索 |  |

### 3.2 S_4 の成分

| 番号 | 主張 | 根拠 | 値 | 事前/探索 | 状態 |
| --- | --- | --- | --- | --- | --- |
| C8 | Δ_block では、[2,1,1] だけの D と交差検証の AUC が [3,1] だけより大きい（bert-base を除く）。[3,1] は Δ_block の成分の分散の割合の大部分と成分の平均の差の割合の半分以上を持つが、因果の文章と非因果の文章をよく分けない。σ では成分の平均の差の割合の大部分が24通りの平均 [4] と一次の成分 [3,1] にあり、交差検証の AUC も [4] か [3,1] だけのときがいちばん大きい（iLLaDA では [2,1,1] だけでもほぼ同じ） | `pca24_sigma_direction.R` → `out/sigma_direction/isotypic.tsv` | Qwen3-4B ①：[2,1,1] だけで交差検証の AUC \V{iso.211.cv.Qwen3-4B}、[3,1] だけで \V{iso.31.cv.Qwen3-4B}、全体 \V{iso.full.cv.Qwen3-4B}；[2,1,1] だけの D と AUC がともに [3,1] だけより大きい行 \V{iso.delta.211gt31.n}/\V{iso.delta.n}（例外 bert-base）；Δ_block の [3,1] の成分の分散の割合 \V{iso.delta.var31.min}〜\V{iso.delta.var31.max}、成分の平均の差の割合 \V{iso.delta.d31.min}〜\V{iso.delta.d31.max}；σ の [4] と [3,1] の成分の平均の差の割合の和（3モデルの最小）\V{iso.sigma.dshare.4.31.min}；σ の [4] か [3,1] だけの交差検証の AUC の最大 \V{iso.sigma.cv.4.31.max}；σ で交差検証の AUC がいちばん大きい成分が [4] か [3,1] のモデル \V{iso.sigma.best.n}/\V{iso.sigma.n}（iLLaDA の [2,1,1] だけ \V{iso.sigma.211.cv.illada}、[3,1] だけ \V{iso.sigma.31.cv.illada}）；表4（Δ_block、\V{iso.t3.gpt2.var31} など）と表5（σ、\V{iso.t4.LLaDA.4.d} など）の各欄 | 探索 |  |

### 3.3 巡回の対比と、書かれた順への近さ（3.3.1 2つの順序での巡回の対比：C9、C9a、C10。3.3.2 書かれた順への近さ：C10a）

| 番号 | 主張 | 根拠 | 値 | 事前/探索 | 状態 |
| --- | --- | --- | --- | --- | --- |
| C9 | 巡回の対比は ℓ_l2r と ℓ_r2l の両方にほぼ同じ大きさであり、σ では打ち消し合う | `pca24_cyclic_dirs.R` → `out/cyclic_dirs/cyclic_by_direction.tsv` | AUC（ℓ_l2r、ℓ_r2l、σ、m）LLaDA \V{cbd.auc.llada.l2r}、\V{cbd.auc.llada.r2l}、\V{cbd.auc.llada.sigma}、\V{cbd.auc.llada.mean}；iLLaDA \V{cbd.auc.illada.l2r}、\V{cbd.auc.illada.r2l}、\V{cbd.auc.illada.sigma}、\V{cbd.auc.illada.mean}；因果の文章の平均 LLaDA ℓ_l2r \V{cbd.meancausal.llada.l2r}、ℓ_r2l \V{cbd.meancausal.llada.r2l}；表6（区間と、因果・非因果の文章の平均、\V{cbd.t5.llada.l2r.lo} など） | 事前（対比は固定済み） |  |
| C9a | σ の PCA では、第1主成分の負荷量がほぼ定数（24通りの平均の向き）で、巡回の型は第4主成分には出ない。巡回の型にいちばん近い主成分は分散の割合が小さく、その得点は因果の文章と非因果の文章を分けない | `pca24_run.R` → `out/summary.tsv`、`out/sigma_*/loadings.tsv`；`pca24_cyclic.R` → `out/cyclic/pc4.tsv` | 第1主成分の分散の割合 \V{spca.pc1.pct.min}〜\V{spca.pc1.pct.max}%；第1主成分の負荷量と定数のベクトルの向きの一致（LLaDA、iLLaDA、bert-base）\V{spca.pc1.const.LLaDA}、\V{spca.pc1.const.iLLaDA}、\V{spca.pc1.const.bert}；第4主成分の負荷量と巡回の型の相関（絶対値の最大）\V{spca.pc4.cor.max}；巡回の型にいちばん近い主成分：相関 \V{spca.best.cor.min}〜\V{spca.best.cor.max}、分散の割合（最大）\V{spca.best.pct.max}%、得点の AUC \V{spca.best.auc.min}〜\V{spca.best.auc.max} | 探索 |  |
| C10 | m の巡回の対比は ℓ_l2r だけより因果の文章と非因果の文章を分ける（3つのコーパス群すべてで区間が正） | `pca24_cyclic_dirs.R` → `out/cyclic_dirs/mean_vs_l2r.tsv` | m の巡回の対比の AUC LLaDA \V{cbd.auc.llada.mean}、iLLaDA \V{cbd.auc.illada.mean}；AUC の差 LLaDA \V{mvl.diff.llada} [\V{mvl.ci_lo.llada}, \V{mvl.ci_hi.llada}]、iLLaDA \V{mvl.diff.illada} [\V{mvl.ci_lo.illada}, \V{mvl.ci_hi.illada}]；コーパス群ごとの区間の下端の最小 \V{mvl.ci_lo.sets.min} | 事前 |  |
| C10a | m^a の一次の係数 c_11（φ_11(π) は書かれた順と π での順の順位相関。正なら書かれた順に近い並べ方ほど確からしい）は、どちらの文章でも正で、因果の文章でずっと大きい。9つの一次の係数で因果 − 非因果の差がいちばん大きい。自己回帰モデルの ℓ でも同じ | `pca24_meanlogp.R` → `out/meanlogp/poly_coef.tsv` | 平均（因果、非因果）LLaDA \V{mpc.c11.c.llada}、\V{mpc.c11.n.llada}；iLLaDA \V{mpc.c11.c.illada}、\V{mpc.c11.n.illada}；差 \V{mpc.c11.diff.llada}（t \V{mpc.c11.t.llada}）、\V{mpc.c11.diff.illada}（t \V{mpc.c11.t.illada}）；2モデル × 3コーパス群の \V{mpc.c11.sets.npos} 通りすべて正（t の最小 \V{mpc.c11.sets.tmin}）；自己回帰モデルの ℓ：\V{apc.c11.npos} モデルすべて正（t \V{apc.c11.tmin}〜\V{apc.c11.tmax}） | 事前（係数は事前、c_11 を取り上げるのは結果を見てから） |  |

### 3.4 σ の逆順に対して対称な部分と反対称な部分（3.4.1 コーパス群をまたいで分けるか：C11。3.4.2 B、C、D が A で分けられること：C12–C14）

| 番号 | 主張 | 根拠 | 値 | 事前/探索 | 状態 |
| --- | --- | --- | --- | --- | --- |
| C11 | σ を V_(4)（24通りの平均）、σ^s の残りの11次元、σ^a に分けると、沙川のコーパスと Claude–Gemini のコーパスの間で、3モデルとも両向きにまたいで分けたのは11次元だけ（V_(4) は6通り中3通り、σ^a は0通り）。ChatGPT のコーパスへは11次元でもまちまち（6通り中2通り。V_(4)、σ^a も2通り）。bert-base の V_(4) は沙川と Claude–Gemini の間ではまたぐが、ChatGPT のコーパスでは向きが逆になる | `pca24_sigma_direction.R` → `out/sigma_direction/holdout.tsv` | 表7（tab.ho）：3つの部分（V_(4)、11次元、σ^a）× 4つの向き × 3モデルの AUC と p（キー ho.t.部分.向き.モデル.auc／.p）；沙川 ⇄ 私たちの \V{ho.sc.n} 通りで p < 0.05 の数：11次元 \V{ho.sc.nsig.11}（p ≤ \V{ho.11.p.max}）、V_(4) \V{ho.sc.nsig.level}、σ^a \V{ho.sc.nsig.anti}（p の最小 \V{ho.anti.sc.pmin}）；ChatGPT のコーパスへの \V{ho.ch.n} 通りで p < 0.05 の数：11次元 \V{ho.ch.nsig.11}、V_(4) \V{ho.ch.nsig.level}、σ^a \V{ho.ch.nsig.anti}；bert-base の V_(4)：沙川 ⇄ 私たちで両向き p < 0.05（表7）、ChatGPT のコーパスへ（どちらから当てはめても）\V{ho.level.bert.sag2chatgpt} | 探索 |  |
| C12 | σ^s の中で因果と非因果の差がいちばん大きいのは A を両端に置く効果で、ψ_A(σ) は因果の文章のほうが小さい。4つの文の効果の和は0なので反対向きの差がほかの文に出るが、いちばん大きい C でも A より小さい。A の長さを入れた回帰でも残る | `pca24_sigma_direction.R` → `out/sigma_direction/sentence_effects.tsv`、`length_control.tsv` | 因果 − 非因果の差 LLaDA \V{se.A.diff.llada}（t \V{se.A.t.llada}）、iLLaDA \V{se.A.diff.illada}（\V{se.A.t.illada}）、bert-base \V{se.A.diff.bert}（\V{se.A.t.bert}）；C：LLaDA \V{se.C.diff.llada}（t \V{se.C.t.llada}）、iLLaDA \V{se.C.diff.illada}（\V{se.C.t.illada}）、bert-base \V{se.C.diff.bert}（\V{se.C.t.bert}）；3モデル × 3コーパス群の \V{se.A.sets.n} 通り中 \V{se.A.sets.nneg} 通りが負；文章を生成した大規模言語モデル別 \V{se.A.gen.nneg}/\V{se.A.gen.n} が負（例外 GPT54 の LLaDA と bert-base）；A の長さとコーパス群を入れた回帰の因果の係数の t \V{lc.causal.t.llada}、\V{lc.causal.t.illada}、\V{lc.causal.t.bert} | 探索 |  |
| C13 | LLaDA と iLLaDA では、ψ_A(σ) の差は ℓ_r2l から来る（ℓ_r2l で正、ℓ_l2r でほぼ0）。bert-base では両方の順序から来る（ℓ_l2r でも負） | `pca24_sigma_l2r_r2l.R` → `out/sigma_l2r_r2l/direction_effects.tsv` | ℓ_r2l：LLaDA \V{de.r2l.diff.llada}（t \V{de.r2l.t.llada}）、iLLaDA \V{de.r2l.diff.illada}（\V{de.r2l.t.illada}）、bert-base \V{de.r2l.diff.bert}（\V{de.r2l.t.bert}）、\V{de.r2l.sets.npos} 通りすべて正（t \V{de.r2l.sets.tmin}〜\V{de.r2l.sets.tmax}）；ℓ_l2r：LLaDA \V{de.l2r.diff.llada}（\V{de.l2r.t.llada}）、iLLaDA \V{de.l2r.diff.illada}（\V{de.l2r.t.illada}）、bert-base \V{de.l2r.diff.bert}（\V{de.l2r.t.bert}） | 探索 |  |
| C14 | ψ_A は「B、C、D がまとまっている並べ方」と「A が B、C、D を分ける並べ方」の比較でもあり、効果の中身は A の位置ではなく B、C、D が A で分けられるかどうか：どの文章でもどちらの順序でも、B、C、D のトークンはまとまっているほうがずっと確からしく（ほかの文の分が大きく正）、A のトークンは端にあるほうが確からしくない（A の分がほぼ同じ大きさで負）。因果の文章では、右から組み立てるとき B、C、D が分けられることの損が大きい。σ ではほかの文のトークンの分が差を担い、A 自身の分は逆向き（正） | `pca24_sigblk_decomp.R` → `out/sigblk/decomp.tsv` | ほかの文のトークン：LLaDA \V{dc.others.diff.llada}（t \V{dc.others.t.llada}）、iLLaDA \V{dc.others.diff.illada}（\V{dc.others.t.illada}）、bert-base \V{dc.others.diff.bert}（\V{dc.others.t.bert}）；\V{dc.others.sets.nneg} 通りすべて負（t \V{dc.others.sets.tweak}〜\V{dc.others.sets.tstrong}）；A 自身：LLaDA \V{dc.A.diff.llada}（t \V{dc.A.t.llada}）、iLLaDA \V{dc.A.diff.illada}（\V{dc.A.t.illada}）、bert-base \V{dc.A.diff.bert}（\V{dc.A.t.bert}）、3コーパス群でも負にならない（t の最小 \V{dc.A.tmin}）；計算し直した値の ψ_A(σ)：LLaDA \V{dc.total.diff.llada}（t \V{dc.total.t.llada}）、iLLaDA \V{dc.total.diff.illada}（\V{dc.total.t.illada}）、bert-base \V{dc.total.diff.bert}（\V{dc.total.t.bert}）；2つの部分の値そのもの（計算し直した値、2つの順序、因果・非因果）：ほかの文の分 \V{dc.lv.oth.min}〜\V{dc.lv.oth.max}、A の分 \V{dc.lv.A.min}〜\V{dc.lv.A.max}、和の絶対値の最大 \V{dc.lv.cancel.max}；ほかの文の分の因果 − 非因果の差：右から LLaDA \V{dc.lv.llada.r2l.oth.diff}（t \V{dc.lv.llada.r2l.oth.t}）、iLLaDA \V{dc.lv.illada.r2l.oth.diff}（\V{dc.lv.illada.r2l.oth.t}）、bert-base \V{dc.lv.bert.r2l.oth.diff}（\V{dc.lv.bert.r2l.oth.t}）、左から \V{dc.lv.llada.l2r.oth.diff}（\V{dc.lv.llada.l2r.oth.t}）、\V{dc.lv.illada.l2r.oth.diff}（\V{dc.lv.illada.l2r.oth.t}）、\V{dc.lv.bert.l2r.oth.diff}（\V{dc.lv.bert.l2r.oth.t}）；表9（tab.tok）の各欄 | 事前（分解の仕方は結果を見る前に決めた。効果そのものは探索） |  |

### 3.5 m の逆順に対して対称な部分（3.5.1 コーパス群をまたいで分けるか：C15。3.5.2 続く文が隣り合うこと：C16–C18）

| 番号 | 主張 | 根拠 | 値 | 事前/探索 | 状態 |
| --- | --- | --- | --- | --- | --- |
| C15 | m^s の11次元の部分は交差検証で m^a に近い強さで分け、4つの向きすべてでコーパス群をまたぐ（24通りの平均 V_(4) は本文で扱わない。結果は出力ファイル。2.7） | `pca24_meanlogp.R` → `out/meanlogp/sym_anti.tsv`、`holdout.tsv` | 交差検証の AUC：m 全体 \V{msa.full.cv.llada}、\V{msa.full.cv.illada}；11次元 \V{msa.sym_no_level.cv.llada}、\V{msa.sym_no_level.cv.illada}；m^a \V{msa.antisymmetric.cv.llada}、\V{msa.antisymmetric.cv.illada}（LLaDA、iLLaDA）；またぐ当てはめの11次元 \V{mho.11.min}〜\V{mho.11.max}（p ≤ \V{mho.11.pmax}）；表10（tab.m.ho）：11次元と m^a × 4つの向き × 2モデルの AUC と p（キー mho.t.部分.向き.モデル.auc／.p） | 事前 |  |
| C16 | 因果の文章は、書かれた順で続く文どうしが（向きを問わず）隣り合う並べ方を好み、非因果の文章にはその好みがない：κ(m) は因果の文章で正、非因果の文章でほぼ0。組ごとには、続く組（AB、BC、CD）の隣り合う効果がすべて正、そうでない組（AC、BD、AD）がすべて負。3コーパス群 × 2モデル、生成元別でもすべて正 | `pca24_meanlogp.R` → `out/meanlogp/adjacency.tsv` | κ(m) の平均（因果、非因果）LLaDA \V{madj.tab.m.llada.c}、\V{madj.tab.m.llada.n}；iLLaDA \V{madj.tab.m.illada.c}、\V{madj.tab.m.illada.n}（非因果の絶対値の最大 \V{madj.nc.absmax}）；差 \V{madj.diff.llada}（t \V{madj.t.llada}）、\V{madj.diff.illada}（t \V{madj.t.illada}）；AUC \V{madj.auc.llada}、\V{madj.auc.illada}；組ごと（因果の文章の平均と差の t）：続く組 \V{madj.pair.cons.cmin} 以上（t ≥ \V{madj.pair.cons.tmin}）、そうでない組 \V{madj.pair.oth.cmax} 以下（t ≤ \V{madj.pair.oth.tmax}）；\V{madj.sets.npos} 通りすべて正；生成元別 \V{madj.gen.npos.llada}/\V{madj.gen.n.llada}、\V{madj.gen.npos.illada}/\V{madj.gen.n.illada}；表11（tab.adj） | 事前 |  |
| C17 | κ(f) = (4/9) c_22(f) + κ(P_(2,2) f)（式。κ の重みの一次の部分は φ_22/18）。一次の部分（書かれた順の端の文 A と D が両端、B と C が真ん中）と二次の部分（場所によらず、どの組が隣り合うか）の両方が因果の文章で大きく、κ(m) の差の約3割と約7割を占める | `pca24_meanlogp.R` → `out/meanlogp/poly_coef.tsv` | 式は \V{id.kappa.lim} 以内で成り立つ（pca24_identities.R。ずれそのものは計算機によって変わるので書かない）；一次の部分の差 \V{madj.tab.fo.llada.diff}（t \V{madj.tab.fo.llada.t}）、\V{madj.tab.fo.illada.diff}（t \V{madj.tab.fo.illada.t}）；二次の部分の差 \V{madj.so.diff.llada}（t \V{madj.so.t.llada}）、\V{madj.so.diff.illada}（t \V{madj.so.t.illada}）；割合 一次 \V{madj.share.fo.llada}、\V{madj.share.fo.illada}、二次 \V{madj.share.so.llada}、\V{madj.share.so.illada}；c_22 の t \V{mpc.quadquad.t.llada}、\V{mpc.quadquad.t.illada} | 事前（式は数学。係数 c_ab と κ の二次の部分は事前、c_22 を取り上げたのは結果を見てから） |  |
| C18 | 隣り合いの好みは2つのマスクを外す順序に同じだけある（κ(ℓ_r2l) = κ(m) − κ(σ)/2）。そのため σ では打ち消し合い、2つの順序を平均した m で最もはっきりする（3.3 の巡回の対比と同じ形） | `pca24_meanlogp.R` → `out/meanlogp/adjacency.tsv`（σ、ℓ_l2r の行） | 差：κ(ℓ_l2r) \V{madj.tab.l2r.llada.diff}、\V{madj.tab.l2r.illada.diff}；κ(ℓ_r2l) \V{madj.r2l.diff.llada}、\V{madj.r2l.diff.illada}；κ(σ) \V{madj.tab.sig.llada.diff}（t \V{madj.tab.sig.llada.t}）、\V{madj.tab.sig.illada.diff}（t \V{madj.tab.sig.illada.t}）；AUC：σ \V{madj.sigma.auc.llada}、\V{madj.sigma.auc.illada}；ℓ_l2r \V{madj.l2r.auc.llada}、\V{madj.l2r.auc.illada}（m は \V{madj.auc.llada}、\V{madj.auc.illada}） | 探索 |  |

### 3.6 自己回帰モデルの ℓ の逆順に対して対称な部分（3.6.1 コーパス群をまたいで分けるか：C19、C21。3.6.2 続く文が隣り合うこと：C20）

| 番号 | 主張 | 根拠 | 値 | 事前/探索 | 状態 |
| --- | --- | --- | --- | --- | --- |
| C19 | 自己回帰モデルでも ℓ^s から24通りの平均を除いた11次元が分け、コーパス群をまたぐ当てはめでも分ける | `pca24_arlogp.R` → `out/arlogp/sym_anti.tsv`、`holdout.tsv` | 11次元の交差検証の AUC \V{asa.11.cv.min}〜\V{asa.11.cv.max}；またぐ当てはめ（5モデル × 4つの向きの20通り）\V{aho.11.min}〜\V{aho.11.max}（p ≤ \V{aho.11.pmax}）；表12（tab.ar） | 事前 |  |
| C20 | 自己回帰モデルでも、因果の文章は続く文が隣り合う並べ方を好み（κ(ℓ) が正。続く組は正、そうでない組は負）、非因果の文章ではほぼ0。5モデル × 3コーパス群の15通り、生成元別 40/40 で正。差の6〜7割は二次の部分（二次の部分も15通りで正） | `pca24_arlogp.R` → `out/arlogp/adjacency.tsv` | κ(ℓ) の平均：因果 \V{aadj.c.min}〜\V{aadj.c.max}、非因果の絶対値の最大 \V{aadj.nc.absmax}；因果 − 非因果の差 \V{aadj.diff.min}〜\V{aadj.diff.max}（t \V{aadj.t.min}〜\V{aadj.t.max}）；正の数：\V{aadj.sets.npos} 通り、二次の部分 \V{aadj.so.sets.npos} 通り、生成した大規模言語モデル別 \V{aadj.gen.npos}/\V{aadj.gen.n}；この量だけの AUC \V{aadj.auc.min}〜\V{aadj.auc.max}；組ごと（因果の文章）：続く組 \V{aadj.pair.cons.cmin} 以上（差の t \V{aadj.pair.cons.tmin}〜\V{aadj.pair.cons.tmax}）、そうでない組 \V{aadj.pair.oth.cmax} 以下（t \V{aadj.pair.oth.tmin}〜\V{aadj.pair.oth.tmax}）；二次の部分の割合 \V{aadj.soshare.min}〜\V{aadj.soshare.max}；表13（tab.ar.adj） | 事前 |  |
| C21 | 自己回帰モデルの ℓ 全体の LDA は、ℓ^a（Δ_block と同じ情報）だけより分ける：Δ_block に含まれない ℓ^s が分けることに加わる | `pca24_arlogp.R` → `out/arlogp/sym_anti.tsv` | 全体 \V{asa.full.cv.min}〜\V{asa.full.cv.max}；ℓ^a だけ \V{asa.anti.cv.min}〜\V{asa.anti.cv.max}；表12（tab.ar） | 事前 |  |

### 3.7 bert-base-uncased

| 番号 | 主張 | 根拠 | 値 | 事前/探索 | 状態 |
| --- | --- | --- | --- | --- | --- |
| C23 | bert-base は、m の中で文の順序に関わる部分（巡回の対比、m^a、m^s の11次元の部分、κ(m)）ではほとんど分けない。しかし σ の、B、C、D が A で分けられる効果は3つの MLM で最も大きく（ほかの文の分 −0.075）、2つの順序の両方から来る | `out/cyclic_dirs/cyclic_by_direction.tsv`、`out/meanlogp/sym_anti.tsv`、`adjacency.tsv`、`out/sigma_direction/sentence_effects.tsv` | 巡回の対比の AUC（ℓ_l2r、ℓ_r2l、σ、m）\V{cbd.auc.bert.min}〜\V{cbd.auc.bert.max}；m^a の交差検証の AUC \V{msa.antisymmetric.cv.bert}；m の11次元の部分 \V{msa.sym_no_level.cv.bert}（またぐ当てはめ \V{mho.bert.11.min}〜\V{mho.bert.11.max}）；κ(m) の差 \V{madj.diff.bert}（t \V{madj.t.bert}、AUC \V{madj.auc.bert}）；ψ_A(σ) の差 \V{se.A.diff.bert}（t \V{se.A.t.bert}）；ほかの文の分 \V{dc.others.diff.bert}（t \V{dc.others.t.bert}） | 探索 | 前の論文との関係は L6 に書く（2026-12-14） |

### 3.8 単語の重なり（Word overlap between sentences）

| 番号 | 主張 | 根拠 | 値 | 事前/探索 | 状態 |
| --- | --- | --- | --- | --- | --- |
| C24 | 単語の重なりの対比 κ_ov も続く組の対比と同じ形をしている（因果の文章では続く文どうしが多く単語を共有し、非因果の文章ではほぼ0）ので、言語モデルの κ は単語の繰り返しかもしれない。κ_ov も因果の文章と非因果の文章を分けるが、その強さはコーパス群と文章を生成した大規模言語モデルで大きく違う（ChatGPT が生成した因果の文章は続く文どうしの重なりが飛び抜けて大きい）。語幹にした版でもほぼ同じ | `pca24_overlap.R` → `out/overlap/overlap_effect.tsv` | AUC 全体 \V{ov.auc.all}；沙川 \V{ov.auc.sagawa}、私たち \V{ov.auc.ours}、ChatGPT \V{ov.auc.chatgpt}；生成元別 ChatGPT \V{ov.auc.gen.chatgpt}、Claude \V{ov.auc.gen.claude}、Gemini \V{ov.auc.gen.gemini}、GPT54 \V{ov.auc.gen.GPT54}；κ_ov の平均：因果 \V{ov.c.all}、非因果 \V{ov.n.all}；ChatGPT の因果 \V{ov.c.chatgpt}、ほかの生成元 \V{ov.c.gen.min}〜\V{ov.c.gen.max}；語幹にした版：AUC 全体 \V{ov.stem.auc.all}、ChatGPT \V{ov.stem.auc.chatgpt}、語形との AUC の差の最大 \V{ov.stem.maxdiff}（重なりを除いた後の AUC では \V{vl.stem.maxdiff}）；表14（tab.ov） | 探索 |  |
| C25 | 言語モデルの続く組の対比は、単語の重なりの対比と、文章の種類の中ではほとんど相関せず、重なりを除いても分ける | `pca24_overlap.R` → `out/overlap/versus_lm.tsv` | マスク言語モデル（m）：相関（因果、非因果）LLaDA \V{vl.cor.causal.llada}、\V{vl.cor.noncausal.llada}；iLLaDA \V{vl.cor.causal.illada}、\V{vl.cor.noncausal.illada}；除いた後の AUC \V{vl.removed.llada}、\V{vl.removed.illada}；z（言語モデル、重なり）\V{vl.z_lm.llada}、\V{vl.z_overlap.llada}；\V{vl.z_lm.illada}、\V{vl.z_overlap.illada}。自己回帰モデル（ℓ）：相関 \V{vl.ar.cor.min}〜\V{vl.ar.cor.max}；除いた後の AUC \V{vl.ar.removed.min}〜\V{vl.ar.removed.max}（除く前 \V{vl.ar.auc.min}〜\V{vl.ar.auc.max}）；z（言語モデル）\V{vl.ar.z_lm.min}〜\V{vl.ar.z_lm.max}；κ(m) の文章の種類の中での相関の絶対値の最大 \V{vl.cor.absmax} | 探索 |  |
| C26 | 単語の重なりがほとんど分けない生成元でも、言語モデルの続く組の対比は分ける | `pca24_overlap.R` → `out/overlap/versus_lm.tsv`（生成元別の行） | 重なりの AUC が GPT54 \V{ov.auc.gen.GPT54}、Gemini31 \V{ov.auc.gen.Gemini31}、私たちのコーパスの Gemini \V{ov.auc.gen.gemini} の生成元で、言語モデルの AUC は LLaDA \V{vl.auc.GPT54.llada}、\V{vl.auc.Gemini31.llada}、\V{vl.auc.gemini.llada}；iLLaDA \V{vl.auc.GPT54.illada}、\V{vl.auc.Gemini31.illada}、\V{vl.auc.gemini.illada}；自己回帰モデル \V{vl.ar.auc.GPT54.min}〜\V{vl.ar.auc.GPT54.max}、\V{vl.ar.auc.Gemini31.min}〜\V{vl.ar.auc.Gemini31.max}、\V{vl.ar.auc.gemini.min}〜\V{vl.ar.auc.gemini.max}；範囲：κ(m) \V{vl.weak.min}〜\V{vl.weak.max}、自己回帰モデル \V{vl.ar.weak.min}〜\V{vl.ar.weak.max} | 探索 |  |
| C27 | ChatGPT のコーパスでは単語の重なりがほぼ完全に分けるので、言語モデルの対比が別に持つ分は小さい | `pca24_overlap.R` → `out/overlap/versus_lm.tsv`（chatgpt の行） | マスク言語モデル：除いた後の AUC \V{vl.chatgpt.removed.llada}、\V{vl.chatgpt.removed.illada}；z \V{vl.chatgpt.z_lm.llada}、\V{vl.chatgpt.z_lm.illada}。自己回帰モデル：除いた後の AUC \V{vl.ar.chatgpt.removed.min}〜\V{vl.ar.chatgpt.removed.max}；z \V{vl.ar.chatgpt.z_lm.min}〜\V{vl.ar.chatgpt.z_lm.max}（重なりのほかに持つ分はない） | 探索 | 限界にも書く |
| C28 | 巡回の対比も単語の重なりでは説明されない | `pca24_overlap.R` → `out/overlap/versus_lm.tsv`（cyclic の行） | 除いた後の AUC：LLaDA の m \V{vl.cyc.removed.llada}、iLLaDA の m \V{vl.cyc.removed.illada}、自己回帰モデル \V{vl.ar.cyc.removed.min}〜\V{vl.ar.cyc.removed.max} | 探索 |  |

## 4. 議論

| 番号 | 主張 | 根拠 | 値 | 事前/探索 | 状態 |
| --- | --- | --- | --- | --- | --- |
| C4 | 確率熱力学では、基準の過程に対して測った経路の作用を、時間反転で符号が変わる部分と変わらない部分に分け、後者を frenesy と呼ぶ。沙川の枠組みでは並べ方の逆順が時間反転にあたり、ブロック単位のエントロピー生成は ℓ^a だけを使うので、ℓ^s は frenesy にあたる。対応は分け方までで、並べ方のプロファイルには基準の過程がなく、揺らぎの定理などは主張しない | Maes, Phys. Rep. 850, 1–33 (2020)（arXiv:1904.10485、式 (15)、(16)） | — | 文献 | 文献を確認済み（2026-12-14）。Front. Phys. 2020 と Basu & Maes 2015 は引かない |
| D1 | Δ_block から作る量（ブロック単位のエントロピー生成 L Δ_block(ABCD)、24通りの値、巡回の対比）はどれも逆順に対して反対称な部分だけを使う（自己回帰モデルは ℓ^a、MLM は m^a と σ^a。Δ_block には 2m^a + σ^a の形でだけ入る）。対称な部分で因果の文章を分けた2つの効果、m と ℓ の続く文が隣り合うこと（κ）と、σ の B、C、D が A で分けられること（A を両端に置く効果、ψ_A）は、重みが逆順で変わらないので、どのモデルでも Δ_block には原理的に現れない | C2、C3、C12、C14、C16、C20 | — | 数学 | B、C、D の読み方に直した（2026-12-14） |
| D2 | 反対称な部分の中では、Δ_block の分けは V_(3,1) より V_(2,1,1) にあり、bert-base を除けば巡回の対比だけで V_(2,1,1) の LDA とほぼ同じだけ分ける（表3、表4）。m^a の c_11 も分ける。一方、エントロピー生成が使わない対称な部分も分ける：m と ℓ の11次元の部分は交差検証で反対称な部分よりやや低いが近い AUC で分け、コーパス群をまたぐ。σ で沙川と Claude–Gemini の間を両向きにまたいだのは11次元の部分だけ。因果の文章の文の隣り合いは、向きのある形（反対称、巡回の対比）と、続く組の向きを問わない形（対称、κ）の両方に出ている。したがって、因果の文章を分けることはエントロピー生成が使う部分に特有ではない（前の論文の結論と合う） | C6、C8、C10a、C11、C15、C16、C19、C20、C21 | — | 探索（根拠に探索を含む） | 言い過ぎを直した（2026-12-14）。沙川がどう考えたかには触れない |
| D3 | 先行研究の量は書かれた文章と1つの並べ方 π だけを比べる：シャッフル検定（言語モデルでは2つのトークン列の対数確率）と Continuous Structure Rate は差 f(ABCD) − f(π) だけで決まり、機械生成文の検出は書かれた文章と1つの並べ方のパープレキシティから作った量を使う。差の重み e_ABCD − e_π は、ABCD 以外のどの π でも一次の成分と二次の成分の両方を持つ。全並べ替えの中での書かれた順の順位と前の論文の中央順位は24個すべてを使うが、1つの値の順位に縮める | `pca24_identities.R` → `out/identities/identities.tsv`（mixed_shuffles の行）；Barzilay & Lapata 2008；Laban et al. 2021；Cedro & Martens 2026（arXiv:2604.18311、式 (1)）；La Cava & Tagarelli 2026（arXiv:2604.25860）；Barzilay & Lee 2004 | 一次と二次の両方を持つ π の数 \V{id.shuffle.mixed}（ABCD 以外の23通りのうち） | 数学・文献 | 文献を確認済み（2026-12-14） |
| D4 | 向きを問わない隣り合いの効果は、文どうしの同じ単語の繰り返しでは説明できない。ただし言い換えや意味の近さは調べていない | C25、C26、C28 | — | — | |
| D5 | コーパスによっては、言語モデルを使わない単語の重なりだけで因果の文章と非因果の文章がほぼ分かれる（ChatGPT のコーパス）。因果の文章を分ける量を評価するときは、この対照を示す必要がある | C24、C27 | — | — | |
| D6 | 書かれた順の値を24通りの中で順位づける量（前の論文の中央順位）は、先頭空白の扱い（トークン化の設定）によって非因果の文章でも 1/2 からずれる。巡回の対比で見れば、因果の文章と非因果の文章の分け方は設定によらない。巡回の対比は書かれた順を1つだけ取り出さず、8通りの並べ方の差で決まるので、書かれた順の値だけが動く影響を受けにくいと考えられる | C7 | — | 探索（根拠の C7 が探索） | 理由は断定しない書き方にする（②-A で書かれた順の値が動く仕組みは調べていない）（2026-12-10） |
| D7 | σ の対称な部分で因果の文章を分ける A を両端に置く効果は、A の位置の効果ではなく、B、C、D が A で分けられることの効果である。B、C、D はまとまっているほうがどの文章でも確からしく、因果の文章では右から組み立てるときにその差が大きい。なぜ右から組み立てるときだけなのかは分からない（L4） | C12、C13、C14 | — | 探索 |  |

## 5. 限界

| 番号 | 主張 | 根拠 | 状態 |
| --- | --- | --- | --- |
| L1 | 並べ方を全部使うので n! 通りの計算が要り、4文の文章でしか確かめていない | — | |
| L2 | 文章はすべて大規模言語モデルが生成したもので、人間が書いた文章で同じ規則性が出るかは分からない | — | |
| L3 | 巡回の対比、B、C、D が A で分けられる効果（A を両端に置く効果）、c_11 と c_22 を取り上げたことは探索で見つけたので、新しい文章で確かめる必要がある。続く組の対比と、m と ℓ の LDA は事前に決めた。多重比較の補正はしていない | 各主張の「事前/探索」；2.7 | 探索に挙げるのはこの3つ（2026-12-14） |
| L4 | LLaDA と iLLaDA で、B、C、D が A で分けられることの損が、右から組み立てるときにだけ因果の文章で大きくなる仕組みは分かっていない | C13、C14 | |
| L6 | bert-base は1つのマスク率（0.15）でしか訓練されていないので、チェーンルールは訓練で見ていないマスク率の条件付き確率を求めることになる（前の論文）。bert-base で m の順序の情報が弱く、σ の B、C、D の効果が強いことが、それで説明できるかは分からない | C23 | 決定（2026-12-14） |
| L7 | 単語の重なりの対照は同じ綴りの単語だけを見ており、言い換えや意味の近さは見ていない | C24、C25 | 2文目（ChatGPT のコーパス）は 3.8 と 4節にあるので外した（2026-12-14） |

## 段落の設計

本文の段落を、書く順に並べた表。段落には `% para: 名前` を付ける。「初めて出す言葉」に挙げた言葉は、その段落より前の段落に出てはいけない（`check_paper.R` が止める）。挙げた言葉はその段落に出ていなければならない。言葉は一つずつ `` ` `` で囲み、`；` で区切る。数式の記号は `$...$` で書く。見出しは数えない。

| 段落 | 主張 | 話題 | 初めて出す言葉 |
| --- | --- | --- | --- |
| abs | C1, C4, C6, C16, C24, D1, D2, D4, D5 | 要旨（1段落、数は入れない、文献番号は使わず沙川の名前で書く）：(1) 沙川のブロック単位のエントロピー生成は文の順を逆にし、因果の文章で大きい傾向。(2) σ と同じく値の一部しか使わない。(3) 4つの文 A〜D の24通りの並べ方の値を並べ方のプロファイルとし、マスクを外す順序の入れ替えと逆順で4つの部分に分ける。(4) エントロピー生成から作る量は反対称な部分だけを使い、対称な部分は frenesy にあたる。(5) 反対称な部分では巡回の対比が分けの大半を担う。(6) 対称な部分も続く文の隣り合いと B、C、D が A で分けられることでほぼ同じくらい分け、コーパス群もまたぐ。(7) 特有ではない。(8) 単語の重なりの対照 |  |
| intro.sagawa | - | 沙川は自己回帰の生成モデルの確率熱力学を作り、GPT-2 で、大規模言語モデルが用意した文章について確かめた。トークンを一つずつ逆にしたエントロピー生成は構文上の人工物に支配されるが、文の順を逆にするブロック単位のエントロピー生成は因果の文章で非因果の文章より大きい傾向がある [sagawa2026] |  |
| intro.ref1 | - | 前の論文 [taguchi2026]：24通りの並べ方で調べ直し、ブロック単位のエントロピー生成が因果の文章を分けるかはトークン化の前に先頭空白を付けるかに左右される。マスク言語モデルの σ（同じトークン列の左からと右からの組み立ての比較）は、条件付き確率が一つの同時分布から来ればどのトークン列でもゼロだが、弱くしか分けない。分けることはエントロピー生成の証拠にならない |  |
| intro.gap | - | どちらの量もモデルが与える値の一部しか使わない：ブロック単位のエントロピー生成は書かれた順と逆順、σ は1つの並べ方での2つの順序。モデルは24通りの並べ方に対数確率を与え、マスク言語モデルは2つの順序で48個。シャッフル検定など先行研究の並べ替えも、書かれた文章を1つの別の並べ方と比べる（4節） |  |
| intro.this | C1, C2, C3, C4, M1, M2, M4 | この論文では、書かれた文章の件数、自己回帰モデルとマスク言語モデルの数（M1、M2、M4 の数の名前）を書き、24通りの値を並べ方のプロファイルとして全部使い、マスクを外す順序の入れ替えと逆順で分ける（m と σ、対称な部分と反対称な部分、4つの部分）。Δ_block から作る量は反対称な部分だけを使い、自己回帰モデルでは ℓ^s と ℓ^a = Δ_block/2。経路の作用の時間反転で符号の変わる部分と変わらない部分（frenesy）にあたる [maes2020] |  |
| intro.find | D2, D4, D5 | 結果の予告：巡回の対比が Δ_block の分けの大半を担う（3.1、3.2）。対称な部分も、続く文の隣り合いと B、C、D が A で分けられることでほぼ同じくらい分ける（3.4〜3.6）ので、分けることはエントロピー生成が使う部分に特有ではない。単語の重なりは続く文の隣り合いを説明しないが、ChatGPT のコーパスはほぼ完全に分ける（3.8）。最後に節の順 |  |
| texts.n | M1 | 文章の数（コーパス別、因果・非因果）と、4つの文 A〜D | `written text`；`causal text`；`non-causal text`；`Claude–Gemini corpus`；`ChatGPT corpus`；`sentences A, B, C and D` |
| texts.sagawa | M1 | 沙川のコーパス5つ（ラベル、それぞれ別の大規模言語モデルが生成、100件ずつ） | `large language model` |
| texts.ref1 | M1 | 前の論文が作った2つのコーパス（因果のグラフ、生成、判定、件数） | `causal graph`；`chain graph`；`empty graph`；`judge model` |
| models | M2, M3 | 文章の解析に使ったモデル（どれも文章の生成には使っていない） | `autoregressive model`；`masked language model`；`masked diffusion language model` |
| proc | M2, M3 | 文への分け方、24通りの並べ方、並べ方の書き方（文の文字を番目の順に並べる。ABCD が書かれた順）、2つの作り方 2-T と 2-S | `sentence token sequence`；`arrangement`；`written arrangement`；`$\pi$`；`$x_\pi$`；`procedure 2-T`；`procedure 2-S`；`sentence character string`；`arranged sentence character string` |
| settings | M2, M3, M5 | 作り方と先頭空白の有無で決まる3つの設定；L | `leading space`；`setting 1`；`setting 2A`；`setting 2B`；`$L$` |
| ar.calc | M2 | 自己回帰モデルの log P と、① での計算し直し |  |
| ar.ab | M5, C22 | ②-A と ②-B は前の論文の保存値（Δ_block）。① についても前の計算が Δ_block を保存しており、計算し直した log P から求めた値はそれと一致する（差の中央値）。照合 | `$\Delta_{\mathrm{block}}$`；`reversed arrangement`；`$\bar{\pi}$` |
| mlm.def | M3 | MLM の log P_ω（マスクを外す順序；左から組み立てると自己回帰モデルと同じ条件付け） | `unmasking order`；`$\omega$`；`left-to-right unmasking`；`right-to-left unmasking`；`$P_{\mathrm{l2r}}$`；`$P_{\mathrm{r2l}}$` |
| mlm.stored | M3, M5 | MLM の保存値（① だけ、精度、bert-base のトークン化） |  |
| mlm.tokens | M4, C14a | 文ごとの寄与のための計算し直し。計算し直した値は保存値と一致する（log P_l2r(x_π)/L の差の絶対値の中央値。単精度の bert-base、bfloat16 の iLLaDA と LLaDA）。照合 |  |
| vec.ell | - | トークンあたりの対数確率 ℓ（自己回帰モデル）、ℓ_ω（MLM）と、並べ方のプロファイル（1件の書かれた文章の24個の値、24次元のベクトルとして扱う）。一般のものを太字の f、成分を f(π) と書く。重みを持つこともある | `log-probability per token`；`arrangement profile`；`$\ell$`；`$\ell_\omega$` |
| vec.msigma | - | マスクを外す順序の入れ替え ω → ω̄。m と σ（σ は前の論文の量）。MLM の48個の値と、m と σ の48個は同じものを表す | `exchange of the unmasking order`；`$\bar{\omega}$`；`mean over the two unmasking orders`；`$m$`；`$\sigma$` |
| vec.delta | - | Δ_ω。Δ_l2r は MLM の Δ_block で、自己回帰モデルの Δ_block も ℓ で書ける。Δ_r2l には自己回帰モデルの生成に対応するものがないので、Δ_block ではない | `$\Delta_\omega$`；`$\bm{\Delta}_{\mathrm{l2r}}$`；`$\bm{\Delta}_{\mathrm{r2l}}$` |
| parts.sa | - | 逆順に対して対称な部分と反対称な部分（それぞれ12次元、f = f^s + f^a）と、それを取る行列 S、A、R | `reversal-symmetric part`；`reversal-antisymmetric part` |
| parts.four | C1 | 4つの部分 m^s、m^a、σ^s、σ^a。それぞれ12次元で、過不足がない。代数と、3つの MLM の保存値での確かめ | `four parts`；`$\bm{m}^{\mathrm{s}}$`；`$\bm{m}^{\mathrm{a}}$`；`$\bm{\sigma}^{\mathrm{s}}$`；`$\bm{\sigma}^{\mathrm{a}}$` |
| parts.delta | C2 | Δ_ω = 2ℓ_ω^a。m^a と σ^a は Δ_l2r と Δ_r2l から決まり、m^s と σ^s はどの Δ_ω からも決まらない。確かめ |  |
| parts.ar | C3 | 自己回帰モデルでは ℓ = ℓ^s + ℓ^a、ℓ^a = Δ_block/2。沙川のブロック単位のエントロピー生成（書かれた順の L Δ_block）は ℓ^a だけを使う。最後に表1を指す | `entropy production`；`block-level entropy production` |
| tab.parts | - | 表1：部分の一覧。行は m、σ（MLM。マスクを外す順序の入れ替えで変わらない／符号が変わる）と ℓ（自己回帰モデル）、列は逆順に対して対称な部分／反対称な部分。各欄に記号、Δ との関係、扱う節。MLM の Δ_block = Δ_l2r = 2m^a + σ^a。3.5 と 3.6 の見出しの label は sec:res-msym、sec:res-ar とする（それまで PDF では ?? と出る） |  |
| s4.def | - | 並べ方を番目から文への対応 π(p) とみなす。対称群 S_4 が番目の付け替え π → π ∘ τ（例：ABCD → BACD）で働き、行列 R_τ で並べ方のプロファイルの24次元の空間に働く。4の分割 λ で名前を付けた5つの S_4 の成分 V_λ に分かれる（Diaconis 1988）。射影 P_λ の指標 χ_λ(τ) は τ の型だけで決まる数で表2に載せる。V_λ の次元は d_λ²。文の付け替えでも同じ5つになる。P_λ は対称でべき等（直交射影）で、互いに直交し、和は I（R_τ は置換行列、指標は χ(τ⁻¹) = χ(τ)、指標の直交関係） | `symmetric group`；`$S_4$`；`isotypic component`；`$V_\lambda$`；`$P_\lambda$`；`cycle type` |
| tab.s4 | - | 表2：S_4 の成分（d_λ、次元、逆順に対して対称・反対称の次元、型ごとの指標と τ の数） |  |
| s4.meaning | - | 成分の意味：V_(4) は24通りの平均。V_(3,1)（一次の成分）はどの文が何番目に来るかで決まる部分（文 i が番目 p に来る6通りの平均の 4 × 4 の表で決まり、表の行と列の和が0なので自由に決まるのは (4−1)² = 9 個）。V_(2,2) と V_(2,1,1)（二次の成分）は二つの文の組と二つの番目の組で決まる部分のうち一次で説明できない部分（V_(2,2) は向きを問わない組、V_(2,1,1) は向きのある組）。V_(1,1,1,1) は並べ方の偶奇 | `mean over the 24 arrangements`；`first-order component`；`second-order component` |
| s4.rev | - | 逆順は番目の付け替えの一つなので各成分は逆順で閉じる。V_(4)、V_(2,2)、V_(1,1,1,1) は逆順に対して対称、V_(3,1) と V_(2,1,1) は対称3次元と反対称6次元に分かれる（表2）。したがって Δ_ω と σ^a は V_(3,1) ⊕ V_(2,1,1) にある |  |
| s4.share | - | 成分の分散の割合と、成分の平均の差の割合の定義 | `variance share`；`mean-difference share` |
| fo.basis | - | 一次の対比：番号 1〜4 の直交多項式（一次・二次・三次）q_a から φ_ab(π) = Σ_i q_a(i) q_b(文 i の番目) を作る。9つは互いに直交し V_(3,1) を張る（長さの2乗は8）。係数は ⟨f, φ_ab⟩/8 | `first-order contrast`；`linear, quadratic and cubic contrasts`；`$\phi_{ab}$` |
| fo.meaning | - | 対比の意味：番目の二次は両端か真ん中か（逆順に対して対称）、番目の一次と三次は反対称。文の二次 × 番目の二次は、端の文が両端、中の文が真ん中に来ること。φ_11(π) は書かれた順と π での順の Spearman の順位相関（ABCD で 1、DCBA で −1、逆順で符号が変わる）。c_11 が正なら書かれた順に近い並べ方ほど f が大きい。φ_11 は V_(3,1) の逆順に対して反対称な部分空間にある | `outer sentences`；`inner sentences`；`the two ends` |
| pca.rows | - | PCA は量・モデル・設定ごとに1回：MLM 3つの σ と Δ_block（= Δ_l2r）、自己回帰モデル5つ × 設定 ①・②-A・②-B の Δ_block。それぞれ、その値があるすべての書かれた文章で行う（件数は 2.2 のとおり） | `principal component analysis`；`PCA` |
| pca.proc | - | 並べ方ごとに文章全体の平均を引くだけで、尺度はそろえず、文章の中では中心化しない。主成分、負荷量（24個の並べ方への重み）、得点（文章ごとの値）。Δ_block は逆順に対して反対称なので、分散が0でない主成分は最大12個（σ は24個）。符号は ABCD の負荷量が正になるように決める | `principal component`；`loading`；`score` |
| pca.cyc | - | まず、Δ_block の PCA で多くのモデルと設定の第4主成分の負荷量が、ABCD、BCDA、CDAB、DABC で大きく正、その逆順 DCBA、ADCB、BADC、CBAD で大きく負だったことを述べる。その形を PCA の後で固定して巡回の型 γ と定義する（前の4通りで +1、後の4通りで −1、ほかの16通りで0。c は巡回の対比の記号なので別の記号にする）。各主成分の負荷量と巡回の型の相関を求め、第4主成分と、相関の絶対値がいちばん大きい主成分を示す（探索） | `cyclic pattern`；`$\gamma$` |
| con.cyc | - | 巡回の対比の定義：どの並べ方のプロファイル f についても c = ⟨f, γ⟩、つまり ABCD、BCDA、CDAB、DABC の値の和 − その逆順の値の和。4つの巡回ではどの文もどの番目にもちょうど1回ずつ来るので、どの文が何番目に来るかの効果は打ち消される。残るのは、隣り合う文の組 AB、BC、CD、DA（各3回）が書かれた向きで並ぶか逆向きで並ぶかの差で、これが向きのある隣り合い。巡回の型は V_(2,1,1) の逆順に対して反対称な部分だけにある。Δ では c = 2 ×（4つの巡回の和） | `cyclic contrast`；`adjacent`；`sentence pair`；`directed adjacency` |
| con.adj | - | 文の組ごとの隣り合うことの効果：その組が隣り合う12通りの値の平均 − 隣り合わない12通りの平均（向きを問わない隣り合い）。続く組の対比：書かれた順で続く組 AB、BC、CD の効果の平均 − ほかの組 AC、BD、AD の効果の平均（式：θ_ij(f)、κ(f)） | `adjacency effect`；`undirected adjacency`；`consecutive pairs`；`consecutive-pair contrast` |
| con.second | C17 | 隣り合うことの効果の重みは V_(3,1) ⊕ V_(2,2) にあり、逆順に対して対称（したがって Δ_ω では0）。V_(2,2) の成分だけから求めた効果が二次の部分で、どの文が何番目に来るかの効果を含まない。組とその残りの組（AB と CD、BC と AD、AC と BD）は同じ値になる（式：θ_ij(P_(2,2) f)、θ_AB = θ_CD など）。κ(f) = (4/9)c_22(f) + κ(P_(2,2) f)：κ の重みの一次の部分は φ_22/18（式のずれを pca24_identities.R で確かめる） | `second-order part` |
| con.ends | - | A を両端に置く効果：A が両端（1番目か4番目）に来る12通りの値の平均 − 真ん中（2番目か3番目）に来る12通りの平均。重みは V_(3,1) の逆順に対して対称な部分にあるので、Δ_ω では0、σ では σ^s だけで決まる（式：ψ_A(f)、ψ_A(Δ_ω) = 0、ψ_A(σ) = ψ_A(σ^s)）。A が端にあると B、C、D は続いた3つの場所に並び、真ん中にあると A がそれらを分けるので、ψ_A は「B、C、D がまとまっている並べ方」−「A が分ける並べ方」でもある | `ends-minus-middle effect` |
| con.tok | C14a | 文ごとの寄与：x_π を 2.2 の規則で4つの文のトークン列に分け、文ごとのトークンの対数確率の和を L で割ったもの。4つの和を足すと ℓ_ω(π)。A を両端に置く効果は24個の値の一次式なので、ℓ_ω の効果は4つの寄与の効果の和にちょうど分かれる。A 自身のトークンの分と、ほかの文（B、C、D）のトークンの分。σ では寄与ごとに2つのマスクを外す順序の差（式：ℓ_ω^(s)(π)、ψ_A の分け方）。計算し直した値の ψ_A(ℓ_r2l) は保存値のものと一致する（文章ごとの相関）。照合 | `the tokens of sentence A`；`the tokens of the other sentences` |
| ov.words | - | 単語の重なりを調べる理由：続く組が隣り合う並べ方をモデルが好むのは、因果の文章では続く文どうしが同じ単語を使う（前の文の結果を次の文でもう一度名指しする）からかもしれない。これを言語モデルを使わず書かれた文章だけから測る。文は書かれた文章を「.」「!」「?」とそれに続く空白の後で区切ったもの。単語は小文字にした a–z の連なりのうち2文字以上で、機能語（付録の一覧）を除いたもの。語形のままの版と、語尾を削った版（-ing、-ed、-ies → -y、-es（s、x、z、ch、sh の後）、-s（-ss でない）のうち最初に当てはまるものを、3文字以上残るときに削る）（単語の集合 𝒲_s） | `word overlap`；`function word`；`word forms`；`stemmed words` |
| ov.contrast | - | 文の組の単語の重なり：2つの文の単語の集合の Jaccard 指数（どちらにも単語がなければ0）。重なりの対比：続く組の重なりの平均 − ほかの組の重なりの平均（続く組の対比と同じ形で、言語モデルを使わない）（式：J_ij、κ_ov） | `Jaccard index`；`overlap contrast` |
| st.groups | - | 比べる範囲：書かれた文章全体、コーパス群ごと（沙川のコーパス5つをまとめたもの、Claude–Gemini のコーパス、ChatGPT のコーパス）、文章を生成した大規模言語モデルごと | `corpus group`；`generating large language model` |
| st.diff | M6 | 文章1件に1つの数（対比、効果、一次の対比の係数、主成分の得点）の比べ方：因果 − 非因果の差と Welch の t 検定（95% 区間）。AUC = 因果の文章の値が非因果の文章の値より大きい確率（同点は半分） | `causal minus non-causal difference`；`Welch's t-test`；`AUC` |
| st.boot | M6 | AUC の 95% 区間は層別ブートストラップ（因果と非因果を別々に復元抽出、\V{st.boot.B} 回、中央の 95%）。2つの AUC の差は同じ抽出で求める | `stratified bootstrap` |
| st.ref1 | M6 | 前の論文の順位双列相関 r は r = 2 AUC − 1。前の論文の量の中央順位（24個の Δ_block の値のうち書かれた順の値より小さいものの割合、等しいものは自身も含め半分） | `midrank` |
| st.lda | M6 | LDA：文章ごとの K 個の数 y_t（プロファイルの24個の値、または下の st.sub の部分空間の正規直交基底での座標）に当てはめる。中心化した行列 Y の特異値分解で η_j² > 10⁻¹⁰ T の右特異ベクトルを並べた Q（K × k）に射影して v_t（k 次元）。u = 平均の差（k 次元）、W（k × k、まとめた群内共分散、式。S は逆順の射影なので別の記号）、w = W⁻¹u、得点 g_t = wᵀv_t、マハラノビス距離 D。K = 1（V_(4)、V_(1,1,1,1)）では得点は成分の定数倍で、当てはめで決まるのは符号だけ（AUC は成分か負の成分の AUC、D は群内の標準偏差で割った平均の差） | `linear discriminant analysis`；`LDA`；`Mahalanobis distance` |
| st.cv | M6 | 交差検証の AUC：因果と非因果をそれぞれなるべく均等に \V{st.folds} 個の組に割り振り、1組ずつ外して当てはめ、外した文章の得点を集めて AUC。\V{st.reps} 回の割り振りで平均 | `cross-validated AUC` |
| st.sub | - | LDA に使う部分空間：各 V_λ だけ（分散がなければ当てはめない）、ほかの4つの成分の和、逆順に対して対称な部分空間、そこから V_(4) を除いた11次元、反対称な部分空間。その直交射影 P_λ、I − P_λ、S、S − P_(4)、A（S − P_(4) が直交射影なのは V_(4) が対称な部分空間に含まれるから）。b_j は直交射影の固有値1の正規直交な固有ベクトル（4つの和はそれぞれの基底を並べたもの）。座標は ⟨f, b_j⟩。正規直交基底の取り方は LDA の結果に効かない |  |
| st.cross | M6 | コーパス群をまたぐ当てはめ：沙川のコーパスか Claude–Gemini のコーパスで当てはめ、ほかのコーパス群で AUC と片側 Wilcoxon 順位和検定の p | `cross-group evaluation`；`one-sided Wilcoxon rank-sum test` |
| st.len | - | A の長さを入れた回帰（式）：MLM ごとに全文章で ψ_A(σ_t) = α_{g(t)} + β_causal ξ_t + β_length ρ_t + ε_t、α はコーパス群ごとの切片、ξ_t は因果なら1、ρ_t は A の相対的な長さ（式：A の単語数 ÷ 4つの文の単語数の平均、単語は空白で区切ったもの）。β_causal の t |  |
| st.ov | - | 重なりを除いた AUC（式）：言語モデルの対比 h_t を h_t = μ_{g(t)} + ν_{g(t)} κ_ov,t + ε_t（コーパス群ごとの切片と傾き）に最小二乗で回帰した残差の AUC。ロジスティック回帰（式）：log odds(ξ_t = 1) = ζ_0 + ζ_h h̃_t + ζ_ov κ̃_ov,t（チルダは集まりの中で標準化、全体ではコーパス群ごとの切片）、z | `AUC with the overlap contrast regressed out` |
| st.prereg | M7 | 事前に決めた解析と探索の定義と、どれがどちらかを記号で箇条書き。事前：m と自己回帰モデルの ℓ の LDA（V_λ だけ・除く、対称・11次元・反対称、コーパス群をまたぐ当てはめ）、κ(f) と κ(P_(2,2) f)、m の c_ab；⟨ℓ_l2r, γ⟩、⟨ℓ_r2l, γ⟩、⟨σ, γ⟩、⟨m, γ⟩ と ⟨m, γ⟩ − ⟨ℓ_l2r, γ⟩ の AUC の差；ψ_A(ℓ_ω) の分け方。探索：σ と Δ_block の PCA、γ、⟨Δ_block, γ⟩；σ と Δ_block の V_λ、σ の対称・反対称の LDA；ψ_A(σ)、ψ_A(ℓ_l2r)、ψ_A(ℓ_r2l)、長さの回帰、2つの分の大きさ；κ(σ)、κ(ℓ_l2r)、c_11 と c_22 を取り上げること；J_ij、κ_ov とその回帰。多重比較の補正はしていない。結果の各結果に事前・探索を付ける。本文で取り上げない事前の解析の結果（m と ℓ の V_λ ごとの LDA など）は、コードと一緒に公開する出力ファイルにある | `pre-specified analysis`；`exploratory analysis` |
| res.pc4 | C5 | Δ_block の PCA で、PC4 から読み取った γ が、ほぼすべてのモデルと設定で PC4 を表す（相関、PC4 が相関の絶対値のいちばん大きい主成分）。例外は2つ：②-B の gpt2・gpt2-medium・gpt2-large では γ は PC5 に、bert-base の Δ_l2r では PC7 に出る（相関）。探索 |  |
| res.cyc | C6 | 巡回の対比 ⟨Δ_block, γ⟩ は設定 ① の全文章で因果と非因果を分ける：AUC は自己回帰モデル5つで 0.609〜0.736、LLaDA と iLLaDA で 0.734 と 0.736、bert-base は 0.535。8つの 95% 区間はすべて 1/2 より上（下端の最小は bert-base の 0.510）。表3。探索（γ は PCA の後で選んだ） |  |
| tab.cyc | C6 | 表3：モデルごとの巡回の対比の AUC と 95% 区間（設定 ①、全文章、MLM は Δ_block = Δ_l2r） |  |
| res.set | C7 | Claude–Gemini と ChatGPT のコーパスの 847 件で、自己回帰モデルの巡回の対比の AUC は設定 ①・②-A・②-B でほとんど変わらない（モデル・コーパス群ごとの差は最大 0.040、Qwen3-4B・ChatGPT のコーパス。差は最も狭い 95% 区間の半分の幅の 0.69 倍以下）。これに対し前の論文の量（書かれた順の中央順位）は設定で変わる：非因果の文章の中央値 − 1/2 は ① で −0.06〜+0.10、②-A で +0.31〜+0.40。探索 |  |
| res.iso.delta | C8 | Δ_block は V_(3,1) と V_(2,1,1) の反対称な部分（それぞれ6次元、表2）にしか成分を持たない（前提）。V_(3,1) は成分の分散の割合の大部分と平均の差の割合の半分以上を持つが、V_(2,1,1) より分けない（Qwen3-4B の例）。V_(2,1,1) だけの D と交差検証の AUC がともに V_(3,1) だけより大きいのは bert-base を除く7モデル。γ は V_(2,1,1) にある（2.6）ので 3.1 と合う。探索 |  |
| tab.iso | C8 | 表4：Δ_block のモデルごとの V_(3,1) の分散の割合と平均の差の割合、V_(3,1) だけ・V_(2,1,1) だけの D と交差検証の AUC、24個の値全体の交差検証の AUC |  |
| res.iso.sigma | C8 | σ では因果と非因果の平均の差が主に V_(4)（24通りの平均）と V_(3,1) にある（成分の平均の差の割合の和が 0.95 以上）が、それらだけの交差検証の AUC は高くない（最大 0.657）。成分1つだけの交差検証の AUC も V_(4) か V_(3,1) がいちばん大きい（3モデルすべて）。iLLaDA では V_(2,1,1) だけでもほぼ同じ。表5。探索 |  |
| tab.iso.sigma | C8 | 表5：σ のモデルごと・成分ごとの平均の差の割合と、その成分だけの交差検証の AUC、最後の行に24個の値全体の交差検証の AUC。注：V_(4) と V_(1,1,1,1) は1次元で、LDA は符号を決めるだけ |  |
| res.dir | C9 | LLaDA と iLLaDA で、巡回の対比 ⟨ℓ_l2r, γ⟩ と ⟨ℓ_r2l, γ⟩ はどちらも分ける（AUC）。因果の文章での平均もほぼ同じ（LLaDA）。σ = ℓ_l2r − ℓ_r2l では ⟨σ, γ⟩ = ⟨ℓ_l2r, γ⟩ − ⟨ℓ_r2l, γ⟩ が打ち消し合い、AUC は 1/2 に近い。事前（γ を固定した後に決めた比較） |  |
| tab.dirs | C9 | 表6：LLaDA と iLLaDA の ⟨ℓ_l2r, γ⟩、⟨ℓ_r2l, γ⟩、⟨σ, γ⟩、⟨m, γ⟩ の AUC と 95% 区間、因果・非因果の文章での平均 |  |
| res.spca | C9a | σ の PCA でも同じ：PC1 は分散の 51〜63% で負荷量はほぼ定数（V_(4) の向き）。PC4 と γ の相関は 0.008 以下。γ にいちばん近い主成分は分散が 1.4% 以下で、得点は分けない。探索 |  |
| res.mean | C10 | ⟨m, γ⟩ は ⟨ℓ_l2r, γ⟩ より分ける：AUC の差と区間（同じ抽出）。3つのコーパス群でも区間はすべて正。事前 |  |
| res.c11 | C10a | 巡回の対比（V_(2,1,1)）のほかに、m^a の一次の係数 c_11 も分ける。φ_11 は書かれた順との順位相関（2.4）。平均はどちらの文章でも正で因果の文章で大きい。差は9つの一次の係数で最大、2モデル × 3コーパス群ですべて正。係数は事前、c_11 の選択は探索。追加の計算はしない（2026-12-13 の判断）。最後に1文：自己回帰モデルの ℓ でも c_11 の差は5モデルすべてで正（t の範囲） |  |
| res.ho | C11 | σ を V_(4)、σ^s の残りの11次元、σ^a に分けた LDA の、コーパス群をまたぐ当てはめ：沙川 ⇄ Claude–Gemini で3モデルとも両向きに分けたのは11次元だけ（V_(4) は6通り中3通り、σ^a は0通り）。ChatGPT のコーパスへは11次元でもまちまち（6通り中2通り）。bert-base の V_(4) は沙川 ⇄ Claude–Gemini ではまたぐが、ChatGPT のコーパスでは向きが逆。探索。表7。V_(4) は1次元なので、LDA は符号を決めるだけ |  |
| tab.ho | C11 | 表7：σ の3つの部分（V_(4)、11次元、σ^a）× 4つの向き（当てはめた群 → 評価した群）× 3モデルの、コーパス群をまたぐ当てはめの AUC と片側の p。注：V_(4) は1次元で、LDA は符号を決めるだけ |  |
| res.ends | C12 | ψ_A(σ) は B、C、D がまとまっている並べ方と A が分ける並べ方の比較（2.6）。その因果 − 非因果の差は負（3モデルとも。3つのコーパス群の9通りすべて、生成した大規模言語モデル別 22/24）。4つの文の効果の和は0で、反対向きの差は主に C に出るが A より小さい。A の相対的な長さを入れた回帰でも残る。表8。探索 |  |
| tab.ends | C12, C13, C14 | 表8：モデルごとの ψ_A(σ)、ψ_C(σ)、ψ_A(ℓ_l2r)、ψ_A(ℓ_r2l)、計算し直した値の ψ_A(σ) とその2つの部分の、因果 − 非因果の差と t |  |
| res.dir3 | C13 | ψ_A(σ) = ψ_A(ℓ_l2r) − ψ_A(ℓ_r2l) で2つの順序に分ける：LLaDA と iLLaDA では差は ψ_A(ℓ_r2l) から来て、ψ_A(ℓ_l2r) はほぼ0。bert-base では ψ_A(ℓ_l2r) も負。ψ_A(ℓ_r2l) の差は9通りすべて正。探索 |  |
| res.tok | C14 | 文ごとの寄与に分けると、効果の中身は A の位置ではなく B、C、D が A で分けられるかどうか（表9）。どちらの順序でも、どの文章でも、ほかの文の分は大きく正、A の分はほぼ同じ大きさで負で、和は小さい。因果の文章を分けるのはその上の小さな差で、右から組み立てるとき、ほかの文の分が因果の文章で大きい（左からは小さいか負）。σ ではほかの文の分が差を担い（9通りすべて負）、A 自身の分は逆向き（正）。分け方は事前、大きさは探索 |  |
| tab.tok | C14 | 表9：計算し直した値の ψ_A(ℓ_l2r)、ψ_A(ℓ_r2l) の2つの部分（ほかの文のトークン、A のトークン）の、因果の文章と非因果の文章の平均と、その差と t。モデル × 順序の6行 |  |
| res.m.ho | C15 | m を3つの部分に分けたうち（11次元の部分は m^s から24通りの平均を除いたもの、と最初の文で注釈）、11次元の部分と m^a の LDA：交差検証の AUC（11次元は m^a に近い）と、コーパス群をまたぐ当てはめ（4つの向き、2モデルすべてで分ける）。V_(4) には触れない（2.7）。事前。表10 |  |
| tab.m.ho | C15 | 表10：m の11次元の部分と m^a × 4つの向き × 2モデルの、コーパス群をまたぐ当てはめの AUC（p）。表7と同じ形 |  |
| res.adj | C16 | κ(m) は因果の文章で正、非因果の文章でほぼ0：因果の文章は続く文が隣り合う並べ方を好み、非因果の文章にはその好みがない。組ごとの θ の符号（続く組はすべて正、そうでない組はすべて負）。コーパス群別、生成元別でもすべて正。この量だけの AUC。事前。表11 |  |
| tab.adj | C16, C17, C18 | 表11：モデル × 量（κ(m)、その一次の部分 (4/9)c_22、二次の部分 κ(P_(2,2) m)、κ(ℓ_l2r)、κ(σ)）ごとの、因果の平均、非因果の平均、差（t）、AUC（一次の部分の AUC は計算していないので —） |  |
| res.adj.split | C17 | κ を一次の部分（A と D が両端、B と C が真ん中）と二次の部分（どの組が隣り合うか）に分ける（2.6 の式）。両方とも因果の文章で大きく、差の約3割と約7割。係数と二次の部分は事前、c_22 を取り上げたのは探索 |  |
| res.adj.dir | C18 | κ(ℓ_l2r) と κ(ℓ_r2l) の差はほぼ同じで、κ(σ) は小さい（AUC は 1/2 未満）。2つの順序を平均した m で最もはっきりする。3.3 の巡回の対比と同じ形。探索 |  |
| res.ar.ho | C19, C21 | 最初に問い：ℓ^a = Δ_block/2 なので、Δ_block（沙川のブロック単位のエントロピー生成）は ℓ の反対称な部分だけを使い、ℓ^s は含まれない（表1）。それでも11次元の部分は交差検証で分け、20通りすべてでコーパス群をまたぐ。ℓ^a に ℓ^s を加えると分けがよくなる。事前。表12 |  |
| tab.ar | C19, C21 | 表12：5モデルの行 × 列（交差検証の AUC：全体、11次元、ℓ^a。またぐ当てはめの11次元の AUC の最小と p の最大） |  |
| res.ar.adj | C20 | κ(ℓ) は因果の文章で正、非因果の文章でほぼ0（MLM と同じ好み）。組ごとの符号、コーパス群別、生成元別。差の6〜7割は二次の部分。事前。表13 |  |
| tab.ar.adj | C20 | 表13：5モデルの行 × 列（κ の因果の平均、非因果の平均、差（t）、AUC、二次の部分の割合） |  |
| res.bert | C23 | 3つの MLM のうち bert-base は、m の順序に関わる部分（巡回の対比、m^a、m の11次元の部分、κ(m)）では弱く、σ の B、C、D が A で分けられる効果は最大（ψ_A(σ) とほかの文の分、表8）で、2つの順序の両方から来る（3.4.2）。最後に結論：どちらの点でも LLaDA 系と違う。理由の一つとして、bert-base は 15% という一つのマスク率でしか訓練されておらず、トークンを一つずつ外す計算は訓練で見ていないマスク率の条件付き確率を求める（前の論文。L6）。新しい表は作らない。探索 |  |
| res.ov | C24 | 冒頭で問いと答え：言語モデルの κ は単語の共有を映すだけかもしれない（2.6）。この節はそれを調べ、答えは「ChatGPT のコーパスを除けば、それ以上のもの」。続いて、κ_ov も κ と同じ形（因果の文章で続く文が単語を多く共有し、非因果ではほぼ0）なので、κ は単語の繰り返しかもしれない。κ_ov だけの AUC は全体 0.657 だが、コーパス群と生成元で大きく違う（ChatGPT の因果の文章は重なりが飛び抜けて大きい）。語幹にした版でもほぼ同じ。探索。表14 |  |
| tab.ov | C24, C25 | 表14：行は全体、3つのコーパス群、7つの生成元（ChatGPT はコーパス群と同じなので重ねない）。列は κ_ov の AUC、κ(m) の AUC（LLaDA、iLLaDA）、重なりを除いた κ(m) の AUC（LLaDA、iLLaDA） |  |
| res.ov.lm | C25, C26, C28 | 言語モデルの続く組の対比は単語の重なりの尺度ではない：文章の種類の中での相関は小さく、重なりを除いても分ける（ロジスティック回帰の z も）。自己回帰モデルも同じ。重なりがほとんど分けない生成元でも分ける。巡回の対比も重なりでは説明されない（最後の1文）。探索 |  |
| res.ov.chatgpt | C27 | ChatGPT のコーパスでは重なりがほぼ完全に分けるので、言語モデルが別に持つ分は小さい（自己回帰モデルは無い）。探索 |  |
| disc.parts | D1 | Δ_block から作る量（L Δ_block(ABCD)、24通りの値、巡回の対比）はどれも反対称な部分だけを使う（自己回帰モデルは ℓ^a、MLM は m^a と σ^a で、Δ_block には 2m^a + σ^a の形でだけ入る。表1）。対称な部分の2つの効果（m と ℓ の κ、σ の ψ_A＝B、C、D が A で分けられること）は重みが逆順で変わらないので、どの Δ_ω でも0で、どのモデルでも Δ_block に現れない |  |
| disc.frenesy | C4 | 経路の作用（基準の過程に対する比）を時間反転で符号が変わる部分と変わらない部分（frenesy）に分ける [maes2020]。沙川の枠組みでは逆順が時間反転で、エントロピー生成は ℓ^a だけを使う。ℓ^s が frenesy にあたる。対応は分け方まで（基準の過程はない、揺らぎの定理などは主張しない） | `time reversal`；`path-space action`；`reference process`；`frenesy` |
| disc.sep | D2 | 反対称な側の分けは V_(2,1,1) に多く、bert-base 以外では巡回の対比だけで V_(2,1,1) の LDA とほぼ同じ（表3、表4）。c_11 も分ける（3.3.2）。対称な側も分ける（表10、表12。σ は表7）。文の隣り合いが両方の部分に出ている。したがって分けることはエントロピー生成が使う部分に特有ではない [taguchi2026] |  |
| disc.split | D7 | A を両端に置く効果は B、C、D が A で分けられる効果：ほかの文のトークンの分はどのモデル・順序・文章でもまとまっているほうが大きい（表9）。因果の文章を分けるのはその上の小さな差で、LLaDA と iLLaDA では右から組み立てるときだけ。理由は分からない（限界） |  |
| disc.ov | D4, D5 | κ は単語の重なりでは説明されない（3.8）。ChatGPT のコーパスは重なりだけでほぼ分かれる（表14）。因果の文章を分ける量は、言語モデルを使わない対照と並べて示すべき。同じ綴りの単語だけを見ている（限界） |  |
| disc.tok | D6 | 前の論文の中央順位はトークン化の設定で変わる（非因果の文章でも ②-A で 1/2 から離れる）が、巡回の対比の AUC はほとんど変わらない（3.1）。理由の候補：巡回の対比は8通りの差で、書かれた順の値だけに頼らない（断定しない） |  |
| disc.prior | D3 | シャッフル検定 [barzilay2008]（言語モデルでは対数確率 [laban2021]）、Continuous Structure Rate [cedro2026]、パープレキシティによる機械生成文の検出 [lacava2026] は書かれた文章と1つの並べ方だけを比べる。前の2つは f(ABCD) − f(π) だけで決まり、その重みはどの π でも一次と二次の成分を持つ（\V{id.shuffle.mixed}）。全並べ替えの中の順位 [barzilay2004] と前の論文の中央順位は1つの値の順位に縮める。プロファイル全体を分けると、これらの効果と、対称・反対称な部分を分けられる | `shuffle test`；`perplexity`；`Continuous Structure Rate` |
| lim.scope | L1, L2 | 並べ方をすべて使うので4文の文章でしか確かめていない（n 文なら n! 個の値）。文章はすべて大規模言語モデルが生成したもので、人間が書いた文章で同じ規則性が出るかは分からない |  |
| lim.explore | L3 | 巡回の対比、B、C、D が A で分けられる効果、c_11 と c_22 を取り上げたことは探索で、新しい文章で確かめる必要がある。続く組の対比と m・ℓ の LDA は事前（2.7）。多重比較の補正はしていない |  |
| lim.mech | L4, L6 | 説明のない2つのこと：LLaDA と iLLaDA で B、C、D が分けられることの損が因果の文章で右から組み立てるときだけ大きいこと（4節）。bert-base が LLaDA 系と違うことが、1つのマスク率 15% で訓練されたことで説明できるか（3.7） |  |
| lim.overlap | L7 | 単語の重なりの対照は同じ綴りの単語だけ（語形のまま、語尾を削った版）。言い換えや意味の近さは見ていない |  |
| concl | C1, C2, D1, D2, D3, D4, D5 | 1段落：(1) 24通りの対数確率を並べ方のプロファイルとし、MLM の48個の値は4つの部分に過不足なく分かれる。(2) Δ_block から作る量はエントロピー生成も含め反対称な部分だけを使う。(3) 因果の文章の違いは、反対称な部分では向きのある隣り合い（巡回の対比）、対称な部分では続く文の向きを問わない隣り合いと B、C、D が A で分けられることで、対称な部分もほぼ同じくらい分ける。(4) 分けることはエントロピー生成が使う部分に特有ではない。(5) 1つの並べ方との比較は位置と文の組の効果を混ぜ、プロファイル全体の分解で分けられる。(6) 続く組の対比は単語の重なりでは説明されないが、ChatGPT のコーパスは重なりだけでほぼ分かれるので、言語モデルを使わない対照と並べて示すべき |  |
| back.contrib | - | 著者の貢献：Elsevier が求める CRediT の役割名で書く（2026-12-16。それまでは田口と Turki の過去の論文と同じ文）。田口：Conceptualization、Methodology、Data curation、Formal analysis、Software、Writing – original draft、Writing – review & editing。Turki：Validation、Writing – original draft、Writing – review & editing |  |
| back.coi | - | 利益相反：なし（PCI 指定の文は、投稿先が TMLR になったので 2026-12-16 に外した） |  |
| back.fund | - | 研究資金：なし。Elsevier の投稿案内の決まり文句で書く（2026-12-16） |  |
| back.data | - | 見出しは Data availability（2026-12-16）。コード、この論文で計算した値、すべての解析の出力ファイル（3節で取り上げない事前の解析を含む）は https://github.com/tagtag/arrangement-profiles にある。リリースは Zenodo に預け、全版の DOI（10.5281/zenodo.25272552）を書く。各ページの下の行が論文を作ったコミットを示す。私たちと ChatGPT のコーパスと前の論文の値は前の論文の Zenodo v2.1.0（10.5281/zenodo.24975472）[taguchi2026]。沙川のコーパスは https://github.com/taksagawa/Paper2026 |  |
| back.ai | - | AI の使い方（前の論文の PCI 版の文を著者2人に合わせる）。見出しは Elsevier の決まった見出し（2026-12-16）。Claude Opus 5.5 で英語の文章と解析・検証のスクリプトを書く支援を受けた。研究の設計、主張と用語は著者が決めた。すべての出力を著者が確かめた。スクリプトは自己テストとリポジトリの検査とともに走らせて確かめた。責任は著者。文章を生成した大規模言語モデルと判定したモデルは 2.1 |  |
| back.ack | - | 謝辞：化研のスーパーコンピュータの計算時間。Elsevier の投稿案内に従い、結論の後の節の最後に置く（2026-12-16） |  |
| app.fw | - | 付録：単語から除いた機能語の一覧（pca24_overlap.R の FUNCTION_WORDS、アルファベット順） |  |
| anon.ai | - | 匿名の版（main_tmlr.tex）の AI の使い方：back.ai と同じ文。ただしスクリプトの確かめはリポジトリではなく「スクリプトに付いた自己テストと検査」と書く。見出しは Use of AI |  |
| anon.data | - | 匿名の版の Data availability：コード、この論文で計算した値、すべての解析の出力ファイルは DOI つきの公開リポジトリにあるが、匿名の査読のため引かない。補足資料に著者名を除いて入れる（解析が描く図は入れない。スクリプトで描き直せる。2026-12-16）。前の論文のコーパスと値の Zenodo（[taguchi2026]）と沙川のコーパスの GitHub は back.data と同じ |  |

## 未決

- 新しいリポジトリは tagtag/arrangement-profiles（2026-12-15 決定）。arXiv に出す日に public にし、v1.0.0 のリリースで得た全版の DOI を本文に入れる（2026-12-16 決定）。2.7 で「本文で取り上げない事前の解析の結果は、コードと一緒に公開する出力ファイルにある」と書いた（2026-12-13）。
- 投稿先は TMLR → JAIR → SciPost Physics Core の順と決めていた（2026-12-16、共著者の了承）が、TMLR は12月の休みで 2027-01-04 まで新規投稿を受け付けず、待てないので Neurocomputing（Elsevier）に出す（2026-12-16。共著者には事後に知らせる）。JAIR は再現性のチェックリストに partially が多すぎ、SciPost Physics Core は生成 AI の規則（文章の手直しを超える使い方はおそらく許されないとする）、Computational Linguistics は敷居が高すぎ、NEJLT は IF がないので外した。TMLR 用の匿名の版（main_tmlr.tex、sec_backmatter_anon.tex）は残す。PCI StatML 用の標本の大きさの根拠は、PCI に出さないので要らない。
- arXiv に 2612.26012 として告知された（v1、2026-12-17）。同じ日に Neurocomputing に投稿した（Regular article、購読型）。README と Zenodo の記録（.zenodo.json の related_identifiers）に arXiv の番号を入れ、v1.0.1 を出す。改訂のときに main_neuro.tex の付録の参照を直す（elsarticle では本文の「Appendix~\ref{app:fw}」が「Appendix Appendix A」になる。2026-12-17 に直さずに出すと決めた）。
