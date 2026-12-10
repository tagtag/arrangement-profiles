# あらすじ：主張と根拠の対応表（並べ方のプロファイルの論文、pca24）

下書き 2026-12-07。言葉は paper/glossary.md に従う。

- 「値」の列は数の名前 `\V{名前}` で書く（paper/numbers_spec.tsv に、読む表・行・列・桁数・成り立つべき条件・主張の番号）。今の値を入れたものは paper/outline_values.md（paper/make_numbers.R が作る。手で直さない）。本文の LaTeX でも同じ `\V{名前}` を使う。
- 「事前/探索」の列：事前 = 結果を見る前に手順と対比を決めた解析。探索 = 結果を見てから選んだ解析。照合 = 再計算と保存値の一致の確認。数学 = 式で決まること。文献 = 引用で支えること。
- 根拠のファイル名は pca24/ からの相対パス。スクリプトはすべて pca24/R/。
- 本文の英語の段落には `% claim: C3` の形で主張の番号を付ける。

## 論文の順

| 節 | 内容 | 主張 |
| --- | --- | --- |
| 1 序論 | 沙川の Δ_block と前の論文の σ は別々に定義された。どちらもモデルが与える値の一部しか使っていない。並べ方24通りの log P を全部使い、2つの「逆にする」操作で分ける | C1–C4 の予告 |
| 2 方法 | コーパスと、文章を生成した大規模言語モデル（2.1）。文章の解析に使ったモデル、トークン化の設定 ①、②-A、②-B、対数確率（2.2）。ℓ、ℓ_ω、m、Δ_ω、σ と4つの部分（2.3）。S_4 の成分と一次の対比（2.4）。PCA（2.5）。巡回の対比、隣り合うことの効果、A を両端に置く効果、文ごとの寄与、単語の重なり（2.6）。統計と、事前に決めた解析と探索の区別（2.7） | C1–C3、M1–M7 |
| 3.1 | Δ_block の PCA：第4主成分が巡回の型。巡回の対比はトークン化の設定に左右されない | C5–C7 |
| 3.2 | どの S_4 の成分が分けているか：Δ_block は二次、σ は24通りの平均と一次 | C8 |
| 3.3 | 巡回の対比は2つのマスクを外す順序の両方にあり、σ では打ち消し合う。σ の PCA にも巡回の型は大きくは出ない | C9、C9a、C10 |
| 3.4 | σ の対称な部分：A を両端に置く効果。右から組み立てる側から来て、ほかの文のトークンが担う | C11–C14 |
| 3.5 | m の対称な部分：向きを問わない隣り合い | C15–C18 |
| 3.6 | 自己回帰モデルの ℓ の対称な部分 | C19–C22 |
| 3.7 | bert-base | C23 |
| 3.8 | 単語の重なりとの比較（言語モデルを使わない対照） | C24–C28 |
| 4 議論 | 4つの部分のうち Δ_block が見るのは反対称な部分だけ。熱力学との対応（エントロピー生成と frenesy）。先行研究の1回の並べ替えの量は成分の混ざったもの。単語の繰り返しでは説明できないが、コーパスによっては単語の重なりだけで分かれる | C4、D1–D5 |
| 5 限界 | 4文だけ、大規模言語モデルが生成した文章だけ、探索で見つけた効果、仕組みが未解明の効果、単語の重なりの対照の範囲 | L1–L7 |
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
| M5 | 自己回帰モデル5つの ②-A、②-B の Δ_block は計算し直さず、前の論文の計算（`block_order_pll.py`；②-A は 2-T、②-B は 2-S、どちらも先頭空白なし）で保存した24通りの値を使う。私たちのコーパスと ChatGPT のコーパスだけで、Qwen3-4B の ②-B だけは7つのコーパス。保存してあるのは Δ_block だけなので、②-A、②-B は Δ_block の解析にだけ使う。MLM は ① だけ（bert-base のトークン化は、先頭空白にも 2-T、2-S にもよらない） | `sources.tsv` の delta2A_*、delta2B_* の行；`pca24_run.R` の読み込みの log（`out/delta2*/log.txt`：prefix_space FALSE、rearrange blocks（②-A）・text（②-B））；`correction/data/runpod_ab/code/`（走らせたコード：block_order_pll.py は GitHub の版に perms を保存する1行を足したもの、rented_run_delta_ab.sh は float32、cuda、SIGMA_PREFIX_SPACE=0、--rearrange blocks / text。17ファイルすべて `MD5SUMS_runpod_code.txt` と一致）；bert-base は前の論文 | \V{set.n.texts}件 × \V{set.n.models}（Qwen3-4B の ②-B は \V{set.n.2B.qwen}件） | 照合 |  |
| M6 | 統計：LDA の交差検証の AUC（\V{st.folds}分割 × \V{st.reps}回）、コーパス群をまたぐ当てはめ（片側 Wilcoxon）、Welch の t 検定、層別ブートストラップ（\V{st.boot.B}回）。AUC と前の論文の r の関係 r = 2 AUC − 1 | `pca24_sigma_direction.R`（lda_cv_auc、detail_rows）、`pca24_cyclic_dirs.R`（boot_auc）；設定の数は各スクリプトの log.txt（`out/sigma_direction/`、`out/meanlogp/`、`out/arlogp/`、`out/cyclic/`、`out/cyclic_dirs/`） | 分割 \V{st.folds}、繰り返し \V{st.reps}、ブートストラップ \V{st.boot.B}（どのスクリプトの log でも同じ） | — | |
| M7 | 事前に決めた解析と探索の区別（各主張の「事前/探索」の列のとおり） | 各スクリプトの冒頭の記述と作業の日付 | — | — | 方法（2.7）で一覧を書き、結果でも各結果に事前・探索を付ける（2026-12-09） |

## 3. 結果

### 3.1 Δ_block の PCA と巡回の対比

| 番号 | 主張 | 根拠 | 値 | 事前/探索 | 状態 |
| --- | --- | --- | --- | --- | --- |
| C5 | Δ_block の PCA で、第4主成分の負荷量は巡回の型になる。例外は bert-base の Δ_l2r と、②-B の gpt2、gpt2-medium、gpt2-large（巡回の型は第5主成分に出る） | `pca24_run.R` → out/<行>/；`pca24_cyclic.R` → `out/cyclic/pc4.tsv` | 相関 \V{pc4.cor.min}〜\V{pc4.cor.max}；例外 \V{pc4.cor.bert}、\V{pc4.cor.2B.min}〜\V{pc4.cor.2B.max} | 探索 |  |
| C6 | 巡回の対比は因果の文章と非因果の文章を分ける（① の全コーパス） | `pca24_cyclic.R` → `out/cyclic/cyclic_contrast.tsv` | AUC gpt2 \V{cyc.auc.gpt2}、gpt2-medium \V{cyc.auc.gpt2-medium}、gpt2-large \V{cyc.auc.gpt2-large}、gpt2-xl \V{cyc.auc.gpt2-xl}、Qwen3-4B \V{cyc.auc.Qwen3-4B}、LLaDA \V{cyc.auc.LLaDA}、iLLaDA \V{cyc.auc.iLLaDA}、bert-base \V{cyc.auc.bert} | 探索（PCA から見つけ、形を固定してから全モデルで求めた） |  |
| C7 | 巡回の対比の AUC は、トークン化の設定 ①、②-A、②-B でほとんど変わらない（95% 区間の幅より小さい）。前の論文の書かれた順の中央順位は ②-A で大きく変わる | `pca24_cyclic.R` → `out/cyclic/settings.tsv`、`settings_spread.tsv` | 差の最大 \V{set.spread.max}（Qwen3-4B、ChatGPT のコーパス）；差 ÷ 95% 区間の半分の幅（モデル・コーパス群ごと、最大）\V{set.spread.over.halfwidth}；中央順位の非因果の中央値 − 0.5：②-A \V{set.mid.2A.min}〜\V{set.mid.2A.max}、① \V{set.mid.1.min}〜\V{set.mid.1.max} | 探索 |  |

### 3.2 S_4 の成分

| 番号 | 主張 | 根拠 | 値 | 事前/探索 | 状態 |
| --- | --- | --- | --- | --- | --- |
| C8 | Δ_block では、[2,1,1] だけの D と交差検証の AUC が [3,1] だけより大きい（bert-base を除く）。[3,1] は Δ_block の成分の分散の割合の大部分と成分の平均の差の割合の半分以上を持つが、因果の文章と非因果の文章をよく分けない。σ では成分の平均の差の割合の大部分が24通りの平均 [4] と一次の成分 [3,1] にあり、交差検証の AUC も [4] か [3,1] だけのときがいちばん大きい（iLLaDA では [2,1,1] だけでもほぼ同じ） | `pca24_sigma_direction.R` → `out/sigma_direction/isotypic.tsv` | Qwen3-4B ①：[2,1,1] だけで交差検証の AUC \V{iso.211.cv.Qwen3-4B}、[3,1] だけで \V{iso.31.cv.Qwen3-4B}、全体 \V{iso.full.cv.Qwen3-4B}；[2,1,1] だけの D と AUC がともに [3,1] だけより大きい行 \V{iso.delta.211gt31.n}/\V{iso.delta.n}（例外 bert-base）；Δ_block の [3,1] の成分の分散の割合 \V{iso.delta.var31.min}〜\V{iso.delta.var31.max}、成分の平均の差の割合 \V{iso.delta.d31.min}〜\V{iso.delta.d31.max}；σ の [4] と [3,1] の成分の平均の差の割合の和（3モデルの最小）\V{iso.sigma.dshare.4.31.min}；σ で交差検証の AUC がいちばん大きい成分が [4] か [3,1] のモデル \V{iso.sigma.best.n}/\V{iso.sigma.n}（iLLaDA の [2,1,1] だけ \V{iso.sigma.211.cv.illada}、[3,1] だけ \V{iso.sigma.31.cv.illada}） | 探索 |  |

### 3.3 巡回の対比と2つのマスクを外す順序

| 番号 | 主張 | 根拠 | 値 | 事前/探索 | 状態 |
| --- | --- | --- | --- | --- | --- |
| C9 | 巡回の対比は ℓ_l2r と ℓ_r2l の両方にほぼ同じ大きさであり、σ では打ち消し合う | `pca24_cyclic_dirs.R` → `out/cyclic_dirs/cyclic_by_direction.tsv` | AUC（ℓ_l2r、ℓ_r2l、σ、m）LLaDA \V{cbd.auc.llada.l2r}、\V{cbd.auc.llada.r2l}、\V{cbd.auc.llada.sigma}、\V{cbd.auc.llada.mean}；iLLaDA \V{cbd.auc.illada.l2r}、\V{cbd.auc.illada.r2l}、\V{cbd.auc.illada.sigma}、\V{cbd.auc.illada.mean}；因果の文章の平均 LLaDA ℓ_l2r \V{cbd.meancausal.llada.l2r}、ℓ_r2l \V{cbd.meancausal.llada.r2l} | 事前（対比は固定済み） |  |
| C9a | σ の PCA では、第1主成分の負荷量がほぼ定数（24通りの平均の向き）で、巡回の型は第4主成分には出ない。巡回の型にいちばん近い主成分は分散の割合が小さく、その得点は因果の文章と非因果の文章を分けない | `pca24_run.R` → `out/summary.tsv`、`out/sigma_*/loadings.tsv`；`pca24_cyclic.R` → `out/cyclic/pc4.tsv` | 第1主成分の分散の割合 \V{spca.pc1.pct.min}〜\V{spca.pc1.pct.max}%；第1主成分の負荷量と定数のベクトルの向きの一致（LLaDA、iLLaDA、bert-base）\V{spca.pc1.const.LLaDA}、\V{spca.pc1.const.iLLaDA}、\V{spca.pc1.const.bert}；第4主成分の負荷量と巡回の型の相関（絶対値の最大）\V{spca.pc4.cor.max}；巡回の型にいちばん近い主成分：相関 \V{spca.best.cor.min}〜\V{spca.best.cor.max}、分散の割合（最大）\V{spca.best.pct.max}%、得点の AUC \V{spca.best.auc.min}〜\V{spca.best.auc.max} | 探索 |  |
| C10 | m の巡回の対比は ℓ_l2r だけより因果の文章と非因果の文章を分ける（3つのコーパス群すべてで区間が正） | `pca24_cyclic_dirs.R` → `out/cyclic_dirs/mean_vs_l2r.tsv` | AUC の差 LLaDA \V{mvl.diff.llada} [\V{mvl.ci_lo.llada}, \V{mvl.ci_hi.llada}]、iLLaDA \V{mvl.diff.illada} [\V{mvl.ci_lo.illada}, \V{mvl.ci_hi.illada}]；コーパス群ごとの区間の下端の最小 \V{mvl.ci_lo.sets.min} | 事前 |  |

### 3.4 σ の対称な部分：A を両端に置く効果

| 番号 | 主張 | 根拠 | 値 | 事前/探索 | 状態 |
| --- | --- | --- | --- | --- | --- |
| C11 | σ^s から24通りの平均を除いた11次元は、コーパス群をまたぐ当てはめでも分ける。24通りの平均と σ^a はコーパス群をまたげない | `pca24_sigma_direction.R` → `out/sigma_direction/holdout.tsv` | 11次元：沙川 → 私たち \V{ho.11.sag2ours.llada}、\V{ho.11.sag2ours.illada}、\V{ho.11.sag2ours.bert}、私たち → 沙川 \V{ho.11.ours2sag.llada}、\V{ho.11.ours2sag.illada}、\V{ho.11.ours2sag.bert}（LLaDA、iLLaDA、bert-base、p ≤ \V{ho.11.p.max}）；24通りの平均：bert-base で沙川 → ChatGPT \V{ho.level.bert.sag2chatgpt}；σ^a：iLLaDA \V{ho.anti.illada.min}〜\V{ho.anti.illada.max} | 探索 |  |
| C12 | σ^s の中身は A を両端に置く効果で、因果の文章で負、非因果の文章ではほぼ0。A の長さを入れた回帰でも残る | `pca24_sigma_direction.R` → `out/sigma_direction/sentence_effects.tsv`、`length_control.tsv` | 因果 − 非因果の差 LLaDA \V{se.A.diff.llada}（t \V{se.A.t.llada}）、iLLaDA \V{se.A.diff.illada}（\V{se.A.t.illada}）、bert-base \V{se.A.diff.bert}（\V{se.A.t.bert}）；3モデル × 3コーパス群の \V{se.A.sets.n} 通り中 \V{se.A.sets.nneg} 通りが負；文章を生成した大規模言語モデル別 \V{se.A.gen.nneg}/\V{se.A.gen.n} が負（例外 GPT54 の LLaDA と bert-base）；A の長さとコーパス群を入れた回帰の因果の係数の t \V{lc.causal.t.llada}、\V{lc.causal.t.illada}、\V{lc.causal.t.bert} | 探索 |  |
| C13 | A を両端に置く効果は ℓ_r2l から来る（ℓ_r2l で正、ℓ_l2r でほぼ0） | `pca24_sigma_l2r_r2l.R` → `out/sigma_l2r_r2l/direction_effects.tsv` | ℓ_r2l：LLaDA \V{de.r2l.diff.llada}（t \V{de.r2l.t.llada}）、iLLaDA \V{de.r2l.diff.illada}（\V{de.r2l.t.illada}）、bert-base \V{de.r2l.diff.bert}（\V{de.r2l.t.bert}）、\V{de.r2l.sets.npos} 通りすべて正（t \V{de.r2l.sets.tmin}〜\V{de.r2l.sets.tmax}）；ℓ_l2r：LLaDA \V{de.l2r.diff.llada}（\V{de.l2r.t.llada}）、iLLaDA \V{de.l2r.diff.illada}（\V{de.l2r.t.illada}）、bert-base \V{de.l2r.diff.bert}（\V{de.l2r.t.bert}） | 探索 |  |
| C14 | σ の A を両端に置く効果は、A 自身のトークンではなく、ほかの文のトークンが担う | `pca24_sigblk_decomp.R` → `out/sigblk/decomp.tsv` | ほかの文のトークン：LLaDA \V{dc.others.diff.llada}（t \V{dc.others.t.llada}）、iLLaDA \V{dc.others.diff.illada}（\V{dc.others.t.illada}）、bert-base \V{dc.others.diff.bert}（\V{dc.others.t.bert}）；\V{dc.others.sets.nneg} 通りすべて負（t \V{dc.others.sets.tweak}〜\V{dc.others.sets.tstrong}）；A 自身は0か正（全体と3コーパス群で t の最小 \V{dc.A.tmin}） | 事前（分解の仕方は結果を見る前に決めた。効果そのものは探索） |  |
| C14a | トークンごとに計算し直した値は保存値と一致し、A を両端に置く効果も再現する | `pca24_sigblk_check.R` → `out/sigblk/check.txt`、`compare.tsv` | ℓ_l2r の差の中央値 bert-base \V{blk.l2r.median.bert}、iLLaDA \V{blk.l2r.median.illada}、LLaDA \V{blk.l2r.median.llada}；文章ごとの相関 \V{blk.endsA.cor.min}〜\V{blk.endsA.cor.max} | 照合 |  |

### 3.5 m の対称な部分：向きを問わない隣り合い

| 番号 | 主張 | 根拠 | 値 | 事前/探索 | 状態 |
| --- | --- | --- | --- | --- | --- |
| C15 | m^s から24通りの平均を除いた11次元は LDA で因果の文章と非因果の文章を分け、コーパス群をまたぐ当てはめでも分ける | `pca24_meanlogp.R` → `out/meanlogp/sym_anti.tsv`、`holdout.tsv` | 交差検証の AUC：m 全体 \V{msa.full.cv.llada}、\V{msa.full.cv.illada}；11次元 \V{msa.sym_no_level.cv.llada}、\V{msa.sym_no_level.cv.illada}；m^a \V{msa.antisymmetric.cv.llada}、\V{msa.antisymmetric.cv.illada}（LLaDA、iLLaDA）；またぐ当てはめ \V{mho.11.min}〜\V{mho.11.max} | 事前 |  |
| C16 | m^s の中身は向きを問わない隣り合い：続く組の対比が因果の文章で大きい。3つのコーパス群すべて、文章を生成した大規模言語モデル別でもすべて正。二次の部分でも残る | `pca24_meanlogp.R` → `out/meanlogp/adjacency.tsv` | 因果 − 非因果の差 \V{madj.diff.llada}（t \V{madj.t.llada}）、\V{madj.diff.illada}（t \V{madj.t.illada}）；3コーパス群 × 2モデルの \V{madj.sets.npos} 通りすべて正；生成した大規模言語モデル別 \V{madj.gen.npos.llada}/\V{madj.gen.n.llada}、\V{madj.gen.npos.illada}/\V{madj.gen.n.illada}；二次の部分 \V{madj.so.diff.llada}（t \V{madj.so.t.llada}）、\V{madj.so.diff.illada}（t \V{madj.so.t.illada}）；この量だけの AUC \V{madj.auc.llada}、\V{madj.auc.illada} | 事前 |  |
| C17 | m の一次の対比では、端の文が両端に、中の文が真ん中に来る並べ方が因果の文章で好まれる | `pca24_meanlogp.R` → `out/meanlogp/poly_coef.tsv` | 文の二次 × 番目の二次 t \V{mpc.quadquad.t.llada}、\V{mpc.quadquad.t.illada} | 事前（表は事前、この係数を取り上げるのは結果を見てから） |  |
| C18 | 続く組の対比は σ には出ず、ℓ_l2r だけだと m より弱い | `pca24_meanlogp.R` → `out/meanlogp/adjacency.tsv`（σ、ℓ_l2r の行） | AUC：σ \V{madj.sigma.auc.llada}、\V{madj.sigma.auc.illada}；ℓ_l2r \V{madj.l2r.auc.llada}、\V{madj.l2r.auc.illada}（m は \V{madj.auc.llada}、\V{madj.auc.illada}） | 探索 |  |

### 3.6 自己回帰モデルの ℓ の対称な部分

| 番号 | 主張 | 根拠 | 値 | 事前/探索 | 状態 |
| --- | --- | --- | --- | --- | --- |
| C19 | 自己回帰モデルでも ℓ^s から24通りの平均を除いた11次元が分け、コーパス群をまたぐ当てはめでも分ける | `pca24_arlogp.R` → `out/arlogp/sym_anti.tsv`、`holdout.tsv` | 11次元 \V{asa.11.cv.min}〜\V{asa.11.cv.max}；またぐ当てはめ \V{aho.11.min}〜\V{aho.11.max}（すべて p < 0.05） | 事前 |  |
| C20 | 自己回帰モデルでも続く組の対比が因果の文章で大きい（5モデル × 3コーパス群の15通りすべて、二次の部分でも15通り、生成した大規模言語モデル別 40/40 で正） | `pca24_arlogp.R` → `out/arlogp/adjacency.tsv` | 因果 − 非因果の差 \V{aadj.diff.min}〜\V{aadj.diff.max}（t \V{aadj.t.min}〜\V{aadj.t.max}）；正の数：\V{aadj.sets.npos} 通り、二次の部分 \V{aadj.so.sets.npos} 通り、生成した大規模言語モデル別 \V{aadj.gen.npos}/\V{aadj.gen.n}；この量だけの AUC \V{aadj.auc.min}〜\V{aadj.auc.max} | 事前 |  |
| C21 | 自己回帰モデルの ℓ 全体の LDA は、ℓ^a（Δ_block と同じ情報）だけより分ける | `pca24_arlogp.R` → `out/arlogp/sym_anti.tsv` | 全体 \V{asa.full.cv.min}〜\V{asa.full.cv.max}；ℓ^a だけ \V{asa.anti.cv.min}〜\V{asa.anti.cv.max} | 事前 |  |
| C22 | 計算し直した Δ_block は前の論文の計算の値と一致する | `pca24_arlogp.R` → `out/arlogp/compare.tsv`；`pca24_check_delta1.R` → `out/check_delta1.txt` | トークンあたりの差の中央値 \V{acmp.median.min}〜\V{acmp.median.max}；巡回の対比の AUC は小数3桁まで同じ（差の最大 \V{acmp.cyc.maxdiff}） | 照合 |  |

### 3.7 bert-base

| 番号 | 主張 | 根拠 | 値 | 事前/探索 | 状態 |
| --- | --- | --- | --- | --- | --- |
| C23 | bert-base は巡回の対比と m^s ではほとんど分けないが、σ の A を両端に置く効果は3つの MLM で最も大きい | `out/cyclic_dirs/cyclic_by_direction.tsv`、`out/meanlogp/sym_anti.tsv`、`adjacency.tsv`、`out/sigma_direction/sentence_effects.tsv` | 巡回の対比の AUC（ℓ_l2r、ℓ_r2l、σ、m）\V{cbd.auc.bert.min}〜\V{cbd.auc.bert.max}；m^s 11次元 \V{msa.sym_no_level.cv.bert}；続く組の対比 \V{madj.diff.bert}（t \V{madj.t.bert}）；A を両端に置く効果 \V{se.A.diff.bert}（t \V{se.A.t.bert}） | 探索 | 前の論文で bert-base を MLM の議論から外した理由との関係を本文で書く |

### 3.8 単語の重なりとの比較

| 番号 | 主張 | 根拠 | 値 | 事前/探索 | 状態 |
| --- | --- | --- | --- | --- | --- |
| C24 | 言語モデルを使わない単語の重なりの対比も因果の文章と非因果の文章を分けるが、その強さはコーパス群と文章を生成した大規模言語モデルで大きく違う | `pca24_overlap.R` → `out/overlap/overlap_effect.tsv` | AUC 全体 \V{ov.auc.all}；沙川 \V{ov.auc.sagawa}、私たち \V{ov.auc.ours}、ChatGPT \V{ov.auc.chatgpt}；生成元別 ChatGPT \V{ov.auc.gen.chatgpt}、Claude \V{ov.auc.gen.claude}、Gemini \V{ov.auc.gen.gemini}、GPT54 \V{ov.auc.gen.GPT54} | 探索 |  |
| C25 | 言語モデルの続く組の対比は、単語の重なりの対比と、文章の種類の中ではほとんど相関せず、重なりを除いても分ける | `pca24_overlap.R` → `out/overlap/versus_lm.tsv` | マスク言語モデル（m）：相関（因果、非因果）LLaDA \V{vl.cor.causal.llada}、\V{vl.cor.noncausal.llada}；iLLaDA \V{vl.cor.causal.illada}、\V{vl.cor.noncausal.illada}；除いた後の AUC \V{vl.removed.llada}、\V{vl.removed.illada}；z（言語モデル、重なり）\V{vl.z_lm.llada}、\V{vl.z_overlap.llada}；\V{vl.z_lm.illada}、\V{vl.z_overlap.illada}。自己回帰モデル（ℓ）：相関 \V{vl.ar.cor.min}〜\V{vl.ar.cor.max}；除いた後の AUC \V{vl.ar.removed.min}〜\V{vl.ar.removed.max}（除く前 \V{vl.ar.auc.min}〜\V{vl.ar.auc.max}）；z（言語モデル）\V{vl.ar.z_lm.min}〜\V{vl.ar.z_lm.max} | 探索 |  |
| C26 | 単語の重なりがほとんど分けない生成元でも、言語モデルの続く組の対比は分ける | `pca24_overlap.R` → `out/overlap/versus_lm.tsv`（生成元別の行） | 重なりの AUC が GPT54 \V{ov.auc.gen.GPT54}、Gemini31 \V{ov.auc.gen.Gemini31}、私たちのコーパスの Gemini \V{ov.auc.gen.gemini} の生成元で、言語モデルの AUC は LLaDA \V{vl.auc.GPT54.llada}、\V{vl.auc.Gemini31.llada}、\V{vl.auc.gemini.llada}；iLLaDA \V{vl.auc.GPT54.illada}、\V{vl.auc.Gemini31.illada}、\V{vl.auc.gemini.illada}；自己回帰モデル \V{vl.ar.auc.GPT54.min}〜\V{vl.ar.auc.GPT54.max}、\V{vl.ar.auc.Gemini31.min}〜\V{vl.ar.auc.Gemini31.max}、\V{vl.ar.auc.gemini.min}〜\V{vl.ar.auc.gemini.max} | 探索 |  |
| C27 | ChatGPT のコーパスでは単語の重なりがほぼ完全に分けるので、言語モデルの対比が別に持つ分は小さい | `pca24_overlap.R` → `out/overlap/versus_lm.tsv`（chatgpt の行） | マスク言語モデル：除いた後の AUC \V{vl.chatgpt.removed.llada}、\V{vl.chatgpt.removed.illada}；z \V{vl.chatgpt.z_lm.llada}、\V{vl.chatgpt.z_lm.illada}。自己回帰モデル：除いた後の AUC \V{vl.ar.chatgpt.removed.min}〜\V{vl.ar.chatgpt.removed.max}；z \V{vl.ar.chatgpt.z_lm.min}〜\V{vl.ar.chatgpt.z_lm.max}（重なりのほかに持つ分はない） | 探索 | 限界にも書く |
| C28 | 巡回の対比も単語の重なりでは説明されない | `pca24_overlap.R` → `out/overlap/versus_lm.tsv`（cyclic の行） | 除いた後の AUC：LLaDA の m \V{vl.cyc.removed.llada}、iLLaDA の m \V{vl.cyc.removed.illada}、自己回帰モデル \V{vl.ar.cyc.removed.min}〜\V{vl.ar.cyc.removed.max} | 探索 |  |

## 4. 議論

| 番号 | 主張 | 根拠 | 値 | 事前/探索 | 状態 |
| --- | --- | --- | --- | --- | --- |
| C4 | 経路の重みを時間反転で反対称と対称に分けるのは確率熱力学の標準的な分け方で、反対称な部分がエントロピー生成、対称な部分が frenesy にあたる。対応は定義の上の分け方までで、揺らぎの定理などは主張しない | Maes, Phys. Rep. 2020（arXiv:1904.10485）；Maes, Front. Phys. 2020；Basu & Maes 2015 | — | 文献 | 文献の確認 |
| D1 | 4つの部分のうち、Δ_block（エントロピー生成）が見るのは反対称な部分だけで、σ^s の A を両端に置く効果と m^s の向きを問わない隣り合いは Δ_block には原理的に現れない | C2、C12、C16 | — | — | |
| D2 | Δ_block の判別力は向きのある隣り合い（巡回の対比）から来ており、frenesy にあたる対称な部分も同じくらい分ける。したがって、因果の文章を分けることを不可逆性の印と読む根拠にはならない | C6、C15、C19、C21 | — | — | 言い過ぎないよう文面を確認 |
| D3 | 先行研究の、1回の並べ替えによる尤度の変化の量（シャッフル検定、Continuous Structure Rate など）は、並べ方のプロファイルの一つの座標で、位置の成分と隣り合いの成分が混ざっている | 文献（プロジェクトの文書 `claude/並べ替え応答ベクトルの先行研究.md`） | — | 文献 | 引用の確認 |
| D4 | 向きを問わない隣り合いの効果は、文どうしの同じ単語の繰り返しでは説明できない。ただし言い換えや意味の近さは調べていない | C25、C26、C28 | — | — | |
| D5 | コーパスによっては、言語モデルを使わない単語の重なりだけで因果の文章と非因果の文章がほぼ分かれる（ChatGPT のコーパス）。因果の文章を分ける量を評価するときは、この対照を示す必要がある | C24、C27 | — | — | |

## 5. 限界

| 番号 | 主張 | 根拠 | 状態 |
| --- | --- | --- | --- |
| L1 | 並べ方を全部使うので n! 通りの計算が要り、4文の文章でしか確かめていない | — | |
| L2 | 文章はすべて大規模言語モデルが生成したもので、人間が書いた文章で同じ規則性が出るかは分からない | — | |
| L3 | A を両端に置く効果、巡回の対比、一次の対比の係数は探索で見つけた。続く組の対比は事前に決めた | 各主張の「事前/探索」 | |
| L4 | A を両端に置く効果が右から組み立てる側でだけ出る仕組みは分かっていない | C13、C14 | |
| L5 | 計算し直した値は GPU の型と数値の精度によって少し違う（bfloat16 の LLaDA で中央値 6e-3） | C14a、C22 | |
| L6 | bert-base について（前の論文で MLM の議論から外した理由との関係） | C23 | 要決定 |
| L7 | 単語の重なりの対照は同じ綴りの単語だけを見ており、言い換えや意味の近さは見ていない。ChatGPT のコーパスでは重なりがほぼ完全に分けるので、言語モデルの対比が別に持つ分は小さい | C25、C27 | |

## 段落の設計

本文の段落を、書く順に並べた表。段落には `% para: 名前` を付ける。「初めて出す言葉」に挙げた言葉は、その段落より前の段落に出てはいけない（`check_paper.R` が止める）。挙げた言葉はその段落に出ていなければならない。言葉は一つずつ `` ` `` で囲み、`；` で区切る。数式の記号は `$...$` で書く。見出しは数えない。

| 段落 | 主張 | 話題 | 初めて出す言葉 |
| --- | --- | --- | --- |
| texts.n | M1 | 文章の数（コーパス別、因果・非因果）と、4つの文 A〜D | `written text`；`causal text`；`non-causal text`；`Claude–Gemini corpus`；`ChatGPT corpus`；`sentences A, B, C and D` |
| texts.sagawa | M1 | 沙川のコーパス5つ（ラベル、それぞれ別の大規模言語モデルが生成、100件ずつ） | `large language model` |
| texts.ref1 | M1 | 前の論文が作った2つのコーパス（因果のグラフ、生成、判定、件数） | `causal graph`；`chain graph`；`empty graph`；`judge model` |
| models | M2, M3 | 文章の解析に使ったモデル（どれも文章の生成には使っていない） | `autoregressive model`；`masked language model`；`masked diffusion language model` |
| proc | M2, M3 | 文への分け方、24通りの並べ方、並べ方の書き方（文の文字を番目の順に並べる。ABCD が書かれた順）、2つの作り方 2-T と 2-S | `sentence token sequence`；`arrangement`；`written arrangement`；`$\pi$`；`$x_\pi$`；`procedure 2-T`；`procedure 2-S`；`sentence character string`；`arranged sentence character string` |
| settings | M2, M3, M5 | 作り方と先頭空白の有無で決まる3つの設定；L | `leading space`；`setting 1`；`setting 2A`；`setting 2B`；`$L$` |
| ar.calc | M2 | 自己回帰モデルの log P と、① での計算し直し |  |
| ar.ab | M5 | ②-A と ②-B は前の論文の保存値（Δ_block） | `$\Delta_{\mathrm{block}}$`；`reversed arrangement`；`$\bar{\pi}$` |
| mlm.def | M3 | MLM の log P_ω（マスクを外す順序；左から組み立てると自己回帰モデルと同じ条件付け） | `unmasking order`；`$\omega$`；`left-to-right unmasking`；`right-to-left unmasking`；`$P_{\mathrm{l2r}}$`；`$P_{\mathrm{r2l}}$` |
| mlm.stored | M3, M5 | MLM の保存値（① だけ、精度、bert-base のトークン化） |  |
| mlm.tokens | M4 | 文ごとの寄与のための計算し直し |  |
| vec.ell | - | トークンあたりの対数確率 ℓ（自己回帰モデル）、ℓ_ω（MLM）と、並べ方のプロファイル（1件の書かれた文章の24個の値、24次元のベクトルとして扱う）。一般のものを太字の f、成分を f(π) と書く。重みを持つこともある | `log-probability per token`；`arrangement profile`；`$\ell$`；`$\ell_\omega$` |
| vec.msigma | - | マスクを外す順序の入れ替え ω → ω̄。m と σ（σ は前の論文の量）。MLM の48個の値と、m と σ の48個は同じものを表す | `exchange of the unmasking order`；`$\bar{\omega}$`；`mean over the two unmasking orders`；`$m$`；`$\sigma$` |
| vec.delta | - | Δ_ω。Δ_l2r は MLM の Δ_block で、自己回帰モデルの Δ_block も ℓ で書ける。Δ_r2l には自己回帰モデルの生成に対応するものがないので、Δ_block ではない | `$\Delta_\omega$`；`$\bm{\Delta}_{\mathrm{l2r}}$`；`$\bm{\Delta}_{\mathrm{r2l}}$` |
| parts.sa | - | 逆順に対して対称な部分と反対称な部分（それぞれ12次元、f = f^s + f^a）と、それを取る行列 S、A、R | `reversal-symmetric part`；`reversal-antisymmetric part` |
| parts.four | C1 | 4つの部分 m^s、m^a、σ^s、σ^a。それぞれ12次元で、過不足がない。代数と、3つの MLM の保存値での確かめ | `four parts`；`$\bm{m}^{\mathrm{s}}$`；`$\bm{m}^{\mathrm{a}}$`；`$\bm{\sigma}^{\mathrm{s}}$`；`$\bm{\sigma}^{\mathrm{a}}$` |
| parts.delta | C2 | Δ_ω = 2ℓ_ω^a。m^a と σ^a は Δ_l2r と Δ_r2l から決まり、m^s と σ^s はどの Δ_ω からも決まらない。確かめ |  |
| parts.ar | C3 | 自己回帰モデルでは ℓ = ℓ^s + ℓ^a、ℓ^a = Δ_block/2。沙川のブロック単位のエントロピー生成（書かれた順の L Δ_block）は ℓ^a だけを使う | `entropy production`；`block-level entropy production` |
| s4.def | - | 並べ方を番目から文への対応 π(p) とみなす。対称群 S_4 が番目の付け替え π → π ∘ τ（例：ABCD → BACD）で働き、行列 R_τ で並べ方のプロファイルの24次元の空間に働く。4の分割 λ で名前を付けた5つの S_4 の成分 V_λ に分かれる（Diaconis 1988）。射影 P_λ の指標 χ_λ(τ) は τ の型だけで決まる数で表1に載せる。V_λ の次元は d_λ²。文の付け替えでも同じ5つになる。P_λ は対称でべき等（直交射影）で、互いに直交し、和は I（R_τ は置換行列、指標は χ(τ⁻¹) = χ(τ)、指標の直交関係） | `symmetric group`；`$S_4$`；`isotypic component`；`$V_\lambda$`；`$P_\lambda$`；`cycle type` |
| tab.s4 | - | 表1：S_4 の成分（d_λ、次元、逆順に対して対称・反対称の次元、型ごとの指標と τ の数） |  |
| s4.meaning | - | 成分の意味：V_(4) は24通りの平均。V_(3,1)（一次の成分）はどの文が何番目に来るかで決まる部分（文 i が番目 p に来る6通りの平均の 4 × 4 の表で決まり、表の行と列の和が0なので自由に決まるのは (4−1)² = 9 個）。V_(2,2) と V_(2,1,1)（二次の成分）は二つの文の組と二つの番目の組で決まる部分のうち一次で説明できない部分（V_(2,2) は向きを問わない組、V_(2,1,1) は向きのある組）。V_(1,1,1,1) は並べ方の偶奇 | `mean over the 24 arrangements`；`first-order component`；`second-order component` |
| s4.rev | - | 逆順は番目の付け替えの一つなので各成分は逆順で閉じる。V_(4)、V_(2,2)、V_(1,1,1,1) は逆順に対して対称、V_(3,1) と V_(2,1,1) は対称3次元と反対称6次元に分かれる（表1）。したがって Δ_ω と σ^a は V_(3,1) ⊕ V_(2,1,1) にある |  |
| s4.share | - | 成分の分散の割合と、成分の平均の差の割合の定義 | `variance share`；`mean-difference share` |
| fo.basis | - | 一次の対比：番号 1〜4 の直交多項式（一次・二次・三次）q_a から φ_ab(π) = Σ_i q_a(i) q_b(文 i の番目) を作る。9つは互いに直交し V_(3,1) を張る（長さの2乗は8）。係数は ⟨f, φ_ab⟩/8 | `first-order contrast`；`linear, quadratic and cubic contrasts`；`$\phi_{ab}$` |
| fo.meaning | - | 対比の意味：番目の二次は両端か真ん中か（逆順に対して対称）、番目の一次と三次は反対称。文の二次 × 番目の二次は、端の文が両端、中の文が真ん中に来ること | `outer sentences`；`inner sentences`；`the two ends` |
| pca.rows | - | PCA は量・モデル・設定ごとに1回：MLM 3つの σ と Δ_block（= Δ_l2r）、自己回帰モデル5つ × 設定 ①・②-A・②-B の Δ_block。それぞれ、その値があるすべての書かれた文章で行う（件数は 2.2 のとおり） | `principal component analysis`；`PCA` |
| pca.proc | - | 並べ方ごとに文章全体の平均を引くだけで、尺度はそろえず、文章の中では中心化しない。主成分、負荷量（24個の並べ方への重み）、得点（文章ごとの値）。Δ_block は逆順に対して反対称なので、分散が0でない主成分は最大12個（σ は24個）。符号は ABCD の負荷量が正になるように決める | `principal component`；`loading`；`score` |
| pca.cyc | - | まず、Δ_block の PCA で多くのモデルと設定の第4主成分の負荷量が、ABCD、BCDA、CDAB、DABC で大きく正、その逆順 DCBA、ADCB、BADC、CBAD で大きく負だったことを述べる。その形を PCA の後で固定して巡回の型 γ と定義する（前の4通りで +1、後の4通りで −1、ほかの16通りで0。c は巡回の対比の記号なので別の記号にする）。各主成分の負荷量と巡回の型の相関を求め、第4主成分と、相関の絶対値がいちばん大きい主成分を示す（探索） | `cyclic pattern`；`$\gamma$` |
| con.cyc | - | 巡回の対比の定義：どの並べ方のプロファイル f についても c = ⟨f, γ⟩、つまり ABCD、BCDA、CDAB、DABC の値の和 − その逆順の値の和。4つの巡回ではどの文もどの番目にもちょうど1回ずつ来るので、どの文が何番目に来るかの効果は打ち消される。残るのは、隣り合う文の組 AB、BC、CD、DA（各3回）が書かれた向きで並ぶか逆向きで並ぶかの差で、これが向きのある隣り合い。巡回の型は V_(2,1,1) の逆順に対して反対称な部分だけにある。Δ では c = 2 ×（4つの巡回の和） | `cyclic contrast`；`adjacent`；`sentence pair`；`directed adjacency` |
| con.adj | - | 文の組ごとの隣り合うことの効果：その組が隣り合う12通りの値の平均 − 隣り合わない12通りの平均（向きを問わない隣り合い）。続く組の対比：書かれた順で続く組 AB、BC、CD の効果の平均 − ほかの組 AC、BD、AD の効果の平均（式：θ_ij(f)、κ(f)） | `adjacency effect`；`undirected adjacency`；`consecutive pairs`；`consecutive-pair contrast` |
| con.second | - | 隣り合うことの効果の重みは V_(3,1) ⊕ V_(2,2) にあり、逆順に対して対称（したがって Δ_ω では0）。V_(2,2) の成分だけから求めた効果が二次の部分で、どの文が何番目に来るかの効果を含まない。組とその残りの組（AB と CD、BC と AD、AC と BD）は同じ値になる（式：θ_ij(P_(2,2) f)、θ_AB = θ_CD など） | `second-order part` |
| con.ends | - | A を両端に置く効果：A が両端（1番目か4番目）に来る12通りの値の平均 − 真ん中（2番目か3番目）に来る12通りの平均。重みは V_(3,1) の逆順に対して対称な部分にあるので、Δ_ω では0、σ では σ^s だけで決まる（式：ψ_A(f)、ψ_A(Δ_ω) = 0、ψ_A(σ) = ψ_A(σ^s)） | `ends-minus-middle effect` |
| con.tok | - | 文ごとの寄与：x_π を 2.2 の規則で4つの文のトークン列に分け、文ごとのトークンの対数確率の和を L で割ったもの。4つの和を足すと ℓ_ω(π)。A を両端に置く効果は24個の値の一次式なので、ℓ_ω の効果は4つの寄与の効果の和にちょうど分かれる。A 自身のトークンの分と、ほかの文（B、C、D）のトークンの分。σ では寄与ごとに2つのマスクを外す順序の差（式：ℓ_ω^(s)(π)、ψ_A の分け方） | `the tokens of sentence A`；`the tokens of the other sentences` |
| ov.words | - | 単語の重なりを調べる理由：続く組が隣り合う並べ方をモデルが好むのは、因果の文章では続く文どうしが同じ単語を使う（前の文の結果を次の文でもう一度名指しする）からかもしれない。これを言語モデルを使わず書かれた文章だけから測る。文は書かれた文章を「.」「!」「?」とそれに続く空白の後で区切ったもの。単語は小文字にした a–z の連なりのうち2文字以上で、機能語（付録の一覧）を除いたもの。語形のままの版と、語尾を削った版（-ing、-ed、-ies → -y、-es（s、x、z、ch、sh の後）、-s（-ss でない）のうち最初に当てはまるものを、3文字以上残るときに削る）（単語の集合 𝒲_s） | `word overlap`；`function word`；`word forms`；`stemmed words` |
| ov.contrast | - | 文の組の単語の重なり：2つの文の単語の集合の Jaccard 指数（どちらにも単語がなければ0）。重なりの対比：続く組の重なりの平均 − ほかの組の重なりの平均（続く組の対比と同じ形で、言語モデルを使わない）（式：J_ij、κ_ov） | `Jaccard index`；`overlap contrast` |
| st.groups | - | 比べる範囲：書かれた文章全体、コーパス群ごと（沙川のコーパス5つをまとめたもの、Claude–Gemini のコーパス、ChatGPT のコーパス）、文章を生成した大規模言語モデルごと | `corpus group`；`generating large language model` |
| st.diff | M6 | 文章1件に1つの数（対比、効果、一次の対比の係数、主成分の得点）の比べ方：因果 − 非因果の差と Welch の t 検定（95% 区間）。AUC = 因果の文章の値が非因果の文章の値より大きい確率（同点は半分） | `causal minus non-causal difference`；`Welch's t-test`；`AUC` |
| st.boot | M6 | AUC の 95% 区間は層別ブートストラップ（因果と非因果を別々に復元抽出、\V{st.boot.B} 回、中央の 95%）。2つの AUC の差は同じ抽出で求める | `stratified bootstrap` |
| st.ref1 | M6 | 前の論文の順位双列相関 r は r = 2 AUC − 1。前の論文の量の中央順位（24個の Δ_block の値のうち書かれた順の値より小さいものの割合、等しいものは自身も含め半分） | `midrank` |
| st.lda | M6 | LDA：文章ごとの K 個の数 y_t（プロファイルの24個の値、または下の st.sub の部分空間の正規直交基底での座標）に当てはめる。中心化した行列 Y の特異値分解で η_j² > 10⁻¹⁰ T の右特異ベクトルを並べた Q（K × k）に射影して v_t（k 次元）。u = 平均の差（k 次元）、W（k × k、まとめた群内共分散、式。S は逆順の射影なので別の記号）、w = W⁻¹u、得点 g_t = wᵀv_t、マハラノビス距離 D | `linear discriminant analysis`；`LDA`；`Mahalanobis distance` |
| st.cv | M6 | 交差検証の AUC：因果と非因果をそれぞれなるべく均等に \V{st.folds} 個の組に割り振り、1組ずつ外して当てはめ、外した文章の得点を集めて AUC。\V{st.reps} 回の割り振りで平均 | `cross-validated AUC` |
| st.sub | - | LDA に使う部分空間：各 V_λ だけ（分散がなければ当てはめない）、ほかの4つの成分の和、逆順に対して対称な部分空間、そこから V_(4) を除いた11次元、反対称な部分空間。その直交射影 P_λ、I − P_λ、S、S − P_(4)、A（S − P_(4) が直交射影なのは V_(4) が対称な部分空間に含まれるから）。b_j は直交射影の固有値1の正規直交な固有ベクトル（4つの和はそれぞれの基底を並べたもの）。座標は ⟨f, b_j⟩。正規直交基底の取り方は LDA の結果に効かない |  |
| st.cross | M6 | コーパス群をまたぐ当てはめ：沙川のコーパスか Claude–Gemini のコーパスで当てはめ、ほかのコーパス群で AUC と片側 Wilcoxon 順位和検定の p | `cross-group evaluation`；`one-sided Wilcoxon rank-sum test` |
| st.len | - | A の長さを入れた回帰（式）：MLM ごとに全文章で ψ_A(σ_t) = α_{g(t)} + β_causal ξ_t + β_length ρ_t + ε_t、α はコーパス群ごとの切片、ξ_t は因果なら1、ρ_t は A の相対的な長さ（式：A の単語数 ÷ 4つの文の単語数の平均、単語は空白で区切ったもの）。β_causal の t |  |
| st.ov | - | 重なりを除いた AUC（式）：言語モデルの対比 h_t を h_t = μ_{g(t)} + ν_{g(t)} κ_ov,t + ε_t（コーパス群ごとの切片と傾き）に最小二乗で回帰した残差の AUC。ロジスティック回帰（式）：log odds(ξ_t = 1) = ζ_0 + ζ_h h̃_t + ζ_ov κ̃_ov,t（チルダは集まりの中で標準化、全体ではコーパス群ごとの切片）、z | `AUC with the overlap contrast regressed out` |
| st.prereg | M7 | 事前に決めた解析と探索の定義と、どれがどちらかを記号で箇条書き。事前：m と自己回帰モデルの ℓ の LDA（V_λ だけ・除く、対称・11次元・反対称、コーパス群をまたぐ当てはめ）、κ(f) と κ(P_(2,2) f)、m の c_ab；⟨ℓ_l2r, γ⟩、⟨ℓ_r2l, γ⟩、⟨σ, γ⟩、⟨m, γ⟩ と ⟨m, γ⟩ − ⟨ℓ_l2r, γ⟩ の AUC の差；ψ_A(ℓ_ω) の分け方。探索：σ と Δ_block の PCA、γ、⟨Δ_block, γ⟩；σ と Δ_block の V_λ、σ の対称・反対称の LDA；ψ_A(σ)、ψ_A(ℓ_l2r)、ψ_A(ℓ_r2l)、長さの回帰、2つの分の大きさ；κ(σ)、κ(ℓ_l2r)、c_22 を取り上げること；J_ij、κ_ov とその回帰。多重比較の補正はしていない。結果の各結果に事前・探索を付ける | `pre-specified analysis`；`exploratory analysis` |
| app.fw | - | 付録：単語から除いた機能語の一覧（pca24_overlap.R の FUNCTION_WORDS、アルファベット順） |  |

## 未決

- 要旨に載せる主張と数値。
