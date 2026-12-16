# 用語集（並べ方のプロファイルの論文、pca24）

下書き 2026-12-07。日本語と記号は決定（記号は読みにくければ後で変える）。英語の列は案（要確認）。

- 「出どころ」が「前の論文」のものは、訂正版（arXiv:2611.23049 v4、sigma-order の correction/CLAIMS.md の 0 節）の定義と英語をそのまま使う。変えるときは変える前に確認する。
- 「使わない言い方」の列は、本文（英語）と、あらすじ・この表以外の文書で使わない。日本語と英語の両方を書く。
- 英語の列の言い回しは一通りに固定する（同じことを別の英単語で言い換えない）。
- 「文章」（text）は「書かれた文章」（と「因果の文章」「非因果の文章」）にだけ使う。並べ替えたものは「並べた文字列」か「トークン列」と呼ぶ（前の論文と同じ）。
- 「逆順」（reversal）は並べ方の π → π̄ にだけ使う。マスクを外す順序の ω → ω̄ は「入れ替え」（exchange）と呼ぶ。
- 「symmetric」は「symmetric group S_4」と「reversal-symmetric」の二つでだけ使い、単独では使わない。
- 作業メモ（pca24/README.md、結果をまとめた文書）の言い方は、この表で置き換える。

## 1. 前の論文から引き継ぐ言葉

### 1-1. 一般の言葉、コーパス、モデル

| 言葉 | 記号 | 英語 | 意味 | 出どころ | 使わない言い方 |
| --- | --- | --- | --- | --- | --- |
| モデル | | model | 言語モデル。この論文では gpt2 系、Qwen3、LLaDA、iLLaDA、bert-base | 前の論文 | |
| 大規模言語モデル | | large language model | Claude、Gemini、ChatGPT のような、文章を生成する言語モデル | 前の論文 | 生成 LLM、LLM；LLM, generator |
| 自己回帰モデル | | autoregressive model | gpt2、gpt2-medium、gpt2-large、gpt2-xl、Qwen3-4B | 前の論文 | AR；AR model, causal LM |
| マスク言語モデル | MLM | masked language model (MLM) | LLaDA、iLLaDA、bert-base | 前の論文 | bidirectional model |
| マスク拡散言語モデル | | masked diffusion language model | 全トークンをマスクした状態から、マスクを外していくことで文章を生成する MLM。LLaDA、iLLaDA | 前の論文 | |
| トークン列 | | token sequence | トークンの並び | 前の論文 | |
| コーパス | | corpus | 書かれた文章の集まり | 前の論文 | dataset |
| 沙川 | | \citet{sagawa2026}（著者名と年、Sagawa (2026)。2026-12-16 に TMLR の書式に合わせて Ref.~[sagawa2026] から変更） | 沙川の論文（PRX Intelligence）と公開コード | 前の論文 | |
| 前の論文 | | \citet{taguchi2026}（著者名と年、Taguchi (2026)。2026-12-16 に Ref.~[taguchi2026] から変更） | 私たちの訂正版の論文（arXiv:2611.23049 v4） | 今回（決定） | 前の版；our previous paper, our earlier work |
| 沙川のコーパス | | the corpora of \citet{sagawa2026} | 沙川が公開した5つのコーパス（Opus46、GPT54、GPT56、Gemini31、Fable5）。各100件の因果の文章と100件の非因果の文章 | 前の論文 | 沙川の5コーパス；Sagawa's corpora |
| 私たちのコーパス | | the Claude–Gemini corpus | Claude と Gemini に生成させたコーパス（連鎖338件、空グラフ350件）。生成に使っていない会社の判定モデル2つで因果のグラフを確かめたもの | 前の論文 | 我々のコーパス、Claude/Gemini コーパス；our corpus |
| ChatGPT のコーパス | | the ChatGPT corpus | 同じ手順で ChatGPT に生成させたコーパス（連鎖79件、空グラフ80件） | 前の論文 | |
| 因果のグラフ、連鎖、空グラフ | | causal graph; chain graph; empty graph | 連鎖は、4つの文が一列に原因から結果へつながるグラフ。空グラフは辺のないグラフ | 前の論文 | causal chain（グラフの意味で） |
| 判定モデル | | judge model | 生成に使っていない会社のモデルで、因果のグラフを確かめるもの | 前の論文 | |
| エントロピー生成 | | entropy production | — | 前の論文（沙川） | |
| ブロック単位のエントロピー生成 | | block-level entropy production | 沙川の用語。文の順を逆にして計算するエントロピー生成。書かれた順の L Δ_block と同じ | 前の論文（沙川） | |
| 確率熱力学 | | stochastic thermodynamics | — | 前の論文（沙川） | 情報熱力学；information thermodynamics |
| 固定の先頭の文脈トークン | | fixed initial context token | 自己回帰モデルで log P(x) を計算するとき、x の前に置く固定のトークン | 前の論文（沙川） | |

### 1-2. 文字列とトークン列

| 言葉 | 記号 | 英語 | 意味 | 出どころ | 使わない言い方 |
| --- | --- | --- | --- | --- | --- |
| 書かれた文章 | | the written text | コーパスに保存されているとおりの1件の文字列。1847件はどれも4つの文からなる | 前の論文 | テキスト；passage, document |
| A、B、C、D | | sentences A, B, C and D | 書かれた文章の中の4つの文を、書かれた文章の中で現れる順に呼ぶ名前 | 前の論文 | |
| 因果の文章、非因果の文章 | | causal texts; non-causal texts | 沙川のコーパスでは沙川のラベルが causal、non-causal のもの。私たちのコーパスと ChatGPT のコーパスでは、因果のグラフが連鎖 A→B→C→D のもの、空グラフのもの | 前の論文 | 因果（名詞として単独で）、非因果（名詞として単独で）；causal（名詞として単独で）, non-causal（名詞として単独で） |
| 文（文字列として） | | sentence character string | 書かれた文章を、文末の「.」「!」「?」の直後の空白一つで区切った各部分 | 前の論文 | |
| 並べ方 | π | arrangement | A、B、C、D の順序。24通りある | 前の論文 | 順列、並べ替え（並べ方の意味で）；permutation, ordering, order（並べ方の意味で） |
| 書かれた順 | | the written arrangement | A B C D の並べ方 | 前の論文 | 元の順；original order, authored order |
| 順を逆にした並べ方 | π̄ | the reversed arrangement | ある並べ方の4つの文の順を逆にした並べ方 | 前の論文 | rev π；reverse order |
| 並べた文字列 | | arranged sentence character string | ある並べ方について、4つの文（文字列として）をその順に空白一つでつないだ文字列 | 前の論文 | |
| 先頭空白を付ける | | with a leading space | 書かれた文章・並べた文字列の頭に空白を一つ足してからトークン化すること | 前の論文 | 空白付き、先頭空白あり；prefix space |
| ① | | setting 1 | Δ_block の計算で、先頭空白を付け、並べた文字列をトークン化する（2-S。2-T と同じトークン列になる） | 前の論文 | |
| 2-S | | procedure 2-S | ある並べ方の並べた文字列（先頭空白を付ける計算では先頭空白を付けたもの）をトークン化したトークン列 | 前の論文 | 並べ替えてからトークン化；re-tokenized |
| 2-T | | procedure 2-T | 書かれた文章（先頭空白を付ける計算では先頭空白を付けたもの）をトークン化し、4つの文（トークン列として）を並べ方の順につないだトークン列 | 前の論文 | |
| ②-A | | setting 2A | Δ_block の計算で、先頭空白を付けず、2-T でトークン列を作る | 前の論文 | |
| ②-B | | setting 2B | Δ_block の計算で、先頭空白を付けず、2-S でトークン列を作る | 前の論文 | |
| トークン化の設定 | | setting | ①、②-A、②-B のどれか | 前の論文 | |
| x_π | x_π | x_π | 並べ方 π のトークン列 | 前の論文 | |
| 文（トークン列として） | | sentence token sequence | トークン列を文の区切りで分けた各部分 | 前の論文 | ブロック（文の意味で）；block（文の意味で） |

### 1-3. 量

| 言葉 | 記号 | 英語 | 意味 | 出どころ | 使わない言い方 |
| --- | --- | --- | --- | --- | --- |
| L | L | L | 書かれた順のトークン列のトークン数（先頭空白を付ける計算では、先頭空白を付けた書かれた文章のトークン数）。① と ②-A では24通りすべて L 個。②-B では L 個でないことがある | 前の論文 | T（コードの変数名） |
| P | P | P | モデルがトークン列 x に与える確率 P(x)。自己回帰モデルでは左から順の条件付き確率の積。MLM では P_l2r、P_r2l | 前の論文 | |
| マスクを外す順序 | ω、ω̄ | unmasking order | MLM で、全トークンをマスクした状態から、どの位置の順にトークンを予測してマスクを外していくか。この論文では左から（l2r）と右から（r2l）の2つだけ。ω はそのどちらか、ω̄ はもう一方（並べ方の π と π̄ に対応させた記号） | 前の論文（記号は今回） | 生成順、組み立て順、逆順（マスクを外す順序について）；generation order, decoding order, direction, reversed unmasking order |
| マスクを外す順序の入れ替え | ω → ω̄ | exchange of the unmasking order | ω を ω̄ にすること | 今回 | 逆順（マスクを外す順序について）；reversal（ω について） |
| 左から組み立てる、右から組み立てる | P_l2r、P_r2l | left-to-right unmasking; right-to-left unmasking | 左端（右端）のトークンから順に一つずつ予測してマスクを外すこと。そうして求めた x の確率が P_l2r(x)（P_r2l(x)） | 前の論文 | l2r、r2l（本文で単独で）；forward, backward |
| σ | σ | σ | σ(x) = [log P_l2r(x) − log P_r2l(x)] / L。24通りのどの並べ方でも L で割る。2-1 の記号では σ(x_π) = ℓ_l2r(π) − ℓ_r2l(π) | 前の論文 | |
| Δ_block | Δ_block | Δ_block | Δ_block(π) = [log P(x_π) − log P(x_π̄)] / L。MLM では log P = log P_l2r だけを使う（自己回帰モデルの左から右の生成に対応する）。MLM では 2-1 の Δ_l2r と同じもの | 前の論文 | Δ（添字なし） |
| D_r2l | （Δ_r2l と書く） | Δ_r2l | 前の論文の CLAIMS.md で定義し、本文には書かなかった量。今回は 2-1 の Δ_ω の ω = r2l として Δ_r2l と書く。自己回帰モデルの生成に対応するものがないので Δ_block ではない、という点を本文に書く | 前の論文（名前は今回変える） | D_r2l |
| ゼロ（のある量） | | zero（言い回しは前の論文に固定） | 量がゼロになることが理論で保証されている場合。σ は、条件付き確率が一つの同時分布から来る MLM では、どのトークン列でもゼロ | 前の論文 | |
| 中央順位 | | midrank | 24通りの並べ方の値の中で、書かれた順の値が占める位置を0〜1で表したもの（使う場合のみ） | 前の論文 | 中央位置；percentile |

## 2. 今回の新しい言葉

### 2-1. 並べ方ごとの値とベクトル

新しく作る記号は ℓ、ℓ_ω、m、Δ_ω（この節）と上付きの s と a（2-3）、巡回の型の γ（2-6、2026-12-09）と、2.6・2.7 の量を式で書くための θ_ij、κ、ψ_A、ℓ_ω^(s)、J_ij、κ_ov（2026-12-10）、ψ_A を A 以外の文に広げた ψ_s（s = B、C、D。2026-12-13）だけ。回帰の係数などその段落の中だけで使う記号（α、β、ξ、ρ、μ、ν、ζ、LDA の Q、u、W、w、g_t）は用語集に入れない。並べ方のプロファイルは太字（𝓵、𝓵_ω、m、σ、Δ_ω、f を太字で）、並べ方 π での値（成分）は細字に (π) を付けて書く。MLM の48個の値は、2つの並べ方のプロファイルを縦に積んだ48次元の列ベクトルとして扱う（2026-12-08）。σ と Δ_block は前の論文の定義のまま、これらで書き直せることを示す（σ の行と Δ_block の行）。

「トークンあたりの対数確率」（ℓ、L で割ったもの）と「トークンの対数確率」（1つのトークンの値）を混同しないよう、英語は "log-probability per token" と "token log-probability" に固定し、"per-token log-probability" は使わない。

| 言葉 | 記号 | 英語 | 意味 | 出どころ | 使わない言い方 |
| --- | --- | --- | --- | --- | --- |
| トークンあたりの対数確率 | ℓ(π)、ℓ_ω(π) | log-probability per token | 自己回帰モデルでは ℓ(π) = log P(x_π) / L（24個）。MLM では ℓ_ω(π) = log P_ω(x_π) / L（ω = l2r、r2l。24個ずつ、合わせて48個） | 今回 | X、logp、L(π)、R(π)；per-token log-probability, normalized log-likelihood |
| 2つのマスクを外す順序の平均 | m(π) | the mean over the two unmasking orders | m(π) = [ℓ_l2r(π) + ℓ_r2l(π)] / 2 | 今回 | M、2方向の平均；average of both directions |
| Δ_ω | Δ_ω(π) | Δ_ω | Δ_ω(π) = ℓ_ω(π) − ℓ_ω(π̄)。Δ_l2r は MLM の Δ_block。Δ_r2l は前の論文の D_r2l。自己回帰モデルでは Δ_block(π) = ℓ(π) − ℓ(π̄) | 今回 | D_r2l |
| 並べ方のプロファイル | f、f(π)（プロファイルは太字、成分は細字に (π)） | arrangement profile | 1件の書かれた文章について、ある量の24通りの並べ方の値を並べたもの。24次元のベクトルとして扱う。一般のものを太字の f、並べ方 π での成分を f(π) と書く。巡回の型、一次の対比、隣り合うことの効果の重みのように、並べ方ごとに一つずつの重みを持つものも並べ方のプロファイルとして扱う（2026-12-09、「並べ方のベクトル」から改名） | 今回 | 並べ方のベクトル、状態ベクトル、応答ベクトル、並べ替え応答ベクトル；arrangement vector, response vector, state vector, permutation vector |
| トークンの対数確率 | | token log-probability | 1つのトークンの対数確率（文ごとの寄与を求めるときに使う） | 今回 | per-token log-probability |

### 2-2. 並べ方の中の場所と隣り合うこと

| 言葉 | 記号 | 英語 | 意味 | 出どころ | 使わない言い方 |
| --- | --- | --- | --- | --- | --- |
| （並べ方の）1番目〜4番目 | | the first (second, third, fourth) place of the arrangement | 並べ方の中で、ある文が何番目に来るか。「位置」は前の論文でトークンの位置に使っているので、文には使わない。「先頭」「末尾」も使わない | 今回 | 先頭（並べ方の場所の意味で）、末尾、位置（文について）；position, slot, beginning, end（場所の意味で） |
| 両端、真ん中 | | the two ends; the middle | 両端 = 1番目か4番目。真ん中 = 2番目か3番目 | 今回 | edges, extremes, center |
| 隣り合う | | adjacent | 二つの文が、並べ方の中で続く番目（1と2、2と3、3と4）にあること。向きは問わない | 今回 | 隣接する；neighbouring, next to each other, contiguous |
| 文の組 | | sentence pair | A–D のうちの二つの文。6組（AB、BC、CD、AC、BD、AD） | 今回 | ペア；pair of blocks |
| 書かれた順で続く組、ほかの組 | | the consecutive pairs; the other pairs | 書かれた順で続く組 = AB、BC、CD。ほかの組 = AC、BD、AD | 今回 | 続く組（略して）；chain pairs, linked pairs |
| 隣り合うことの効果 | θ_ij(f)（2026-12-10） | adjacency effect | 文の組ごとに、その組が隣り合う12通りの並べ方の値の平均 − 隣り合わない12通りの平均。式：θ_ij(f) = (1/12)Σ_{i と j が隣り合う π} f(π) − (1/12)Σ_{隣り合わない π} f(π)（本文では番目の差 π⁻¹(i) − π⁻¹(j) の絶対値が1かどうかで書く。π⁻¹(i) は文 i の番目） | 今回 | 隣接の効果；neighbour effect |
| 続く組の対比 | κ(f)（2026-12-10） | consecutive-pair contrast | 書かれた順で続く組の隣り合うことの効果の平均 − ほかの組の平均（事前に決めた主な対比）。式：κ(f) = ⅓[θ_AB + θ_BC + θ_CD] − ⅓[θ_AC + θ_BD + θ_AD] | 今回 | chain_vs_other；chain contrast |
| 巡回の対比 | c | cyclic contrast | 並べ方 ABCD、BCDA、CDAB、DABC の値の和 − その順を逆にした並べ方 DCBA、ADCB、BADC、CBAD の値の和。4つの巡回では各文が各番目に一度ずつ来るので、どの文が何番目にあるかの効果は打ち消される | 今回 | 巡回の型（対比の意味で）；cycle contrast, rotation contrast |
| 向きのある隣り合い、向きを問わない隣り合い | | directed adjacency; undirected adjacency | 向きのある = ある文の次にある文が来ること（X の次が Y と Y の次が X を区別する）。向きを問わない = 隣り合うかどうかだけ | 今回 | 向きのある隣接、向きを問わない隣接；ordered adjacency, unordered adjacency |
| A を両端に置く効果 | ψ_A(f)（2026-12-10）、ψ_s(f)（s = B、C、D。2026-12-13） | ends-minus-middle effect of sentence A; ends-minus-middle effect of sentence s | A を両端に置いた12通りの並べ方の値の平均 − 真ん中に置いた12通りの平均。式：ψ_A(f) = (1/12)Σ_{π⁻¹(A)∈{1,4}} f(π) − (1/12)Σ_{π⁻¹(A)∈{2,3}} f(π)。ほかの文 s（B、C、D）を両端に置く効果 ψ_s(f) も、A を s に置き換えて同じに定める。どの並べ方でも両端に2つ、真ん中に2つの文が来るので ψ_A(f) + ψ_B(f) + ψ_C(f) + ψ_D(f) = 0。A が端にある並べ方では B、C、D が続いた3つの場所に並び、真ん中にある並べ方では A がそれらを分ける（片側に1つ、反対側に2つ）ので、ψ_A(f) は「B、C、D がまとまっている並べ方」の平均 −「A が B、C、D を分ける並べ方」の平均でもある（英語では stay together、A splits them） | 今回 | A の両端の効果、両端効果；edge effect, end effect |
| 端の文、中の文 | | the outer sentences; the inner sentences | 端の文 = A と D、中の文 = B と C（書かれた順で） | 今回 | edge sentences |

### 2-3. 分解

| 言葉 | 記号 | 英語 | 意味 | 出どころ | 使わない言い方 |
| --- | --- | --- | --- | --- | --- |
| 逆順に対して対称な部分、反対称な部分；逆順に対して対称な部分空間、反対称な部分空間；11次元の部分空間、11次元の部分 | f^s、f^a | reversal-symmetric part; reversal-antisymmetric part; reversal-symmetric subspace; reversal-antisymmetric subspace; 11-dimensional subspace; 11-dimensional part | 並べ方のプロファイル f について、f^s(π) = [f(π) + f(π̄)] / 2、f^a(π) = [f(π) − f(π̄)] / 2。それぞれ12次元。f = f^s + f^a。Δ_ω は反対称な部分だけからなる（Δ_ω = 2 ℓ_ω^a）。部分（part）はある f から作る値、部分空間（subspace）はそれが入る場所で、どの f にも共通：逆順に対して対称な部分空間は、逆順で値が変わらない並べ方のプロファイル全体（12次元、S の像）で、f^s は f をそこへ直交射影したもの。反対称な部分空間も同じ（A の像）。逆順に対して対称な部分空間のうち V_(4) に直交する11次元の部分空間を「11次元の部分空間」、f のその成分を「11次元の部分」と呼ぶ（24通りの平均を除いた対称な部分） | 今回 | 逆順で対称な半分、対称な半分；symmetric half, even part, odd part |
| 4つの部分 | m^s、m^a、σ^s、σ^a | the four parts | MLM の48個の値を m と σ に分け、それぞれを逆順に対して対称な部分と反対称な部分に分けたもの。m^a = (Δ_l2r + Δ_r2l) / 4、σ^a = (Δ_l2r − Δ_r2l) / 2。σ^s は A を両端に置く効果を含む。m^s はどの Δ_ω にも σ^a にも入らない | 今回 | 4つの象限；quadrants, sectors |
| 24通りの平均 | | the mean over the 24 arrangements | 並べ方のプロファイルの24個の値の平均。対称な部分に入る | 今回 | 水準、全体の水準、レベル；level（24通りの平均の意味で）, baseline |
| 対称群 S_4 | S_4 | symmetric group S_4 | 4つの文の並べ方全体のなす群 | 一般（数学） | |
| S_4 の成分 | V_(4)、V_(3,1)、V_(2,2)、V_(2,1,1)、V_(1,1,1,1)（本文。添字は4の分割 λ。あらすじと出力の表では [4]、[3,1] … とも書く。本文で角括弧を使わないのは文献番号と紛れるため、2026-12-09） | isotypic component | 24次元の空間を、並べ方の付け替えで互いに混ざらない5つの部分空間に分けたもの（Diaconis 1988）。次元は 1、9、4、9、1 | 一般（数学） | 既約成分；irreducible component, irrep |
| 一次の成分、二次の成分 | V_(3,1)；V_(2,2) と V_(2,1,1)（あらすじと出力の表では [3,1] など） | first-order component; second-order components | 一次 = どの文が何番目に来るかで決まる部分。二次 = 二つの文の組と二つの番目の組で決まる部分のうち、一次で説明できない部分。本文で意味を説明する | 今回 | linear component, pairwise component |
| 成分の分散の割合 | | variance share of a component | 文章ごとの並べ方のプロファイルから全文章の平均を引いたものの2乗和のうち、その S_4 の成分に入る割合 | 今回 | |
| 成分の平均の差の割合 | | mean-difference share of a component | 因果の文章の平均と非因果の文章の平均の差（24次元のベクトル）の長さの2乗のうち、その S_4 の成分に入る割合 | 今回 | |
| 二次の部分（隣り合うことの効果、続く組の対比の） | θ_ij(P_(2,2) f)、κ(P_(2,2) f) | second-order part of the adjacency effect; second-order part of the consecutive-pair contrast | 隣り合うことの効果を、並べ方のプロファイルの V_(2,2) の成分だけから求めたもの。どの文が何番目に来るかの効果を含まない。組とその残りの組（AB と CD、BC と AD、AC と BD）は同じ値になる。続く組の対比についても同じく κ(P_(2,2) f) を二次の部分と呼ぶ（場所によらず、どの組が隣り合うかだけで決まる） | 今回 | 位置の効果を除いた部分；position-free part |
| 一次の部分（続く組の対比の） | (4/9) c_22(f) | first-order part of the consecutive-pair contrast | 続く組の対比 κ(f) のうち、並べ方のプロファイルの一次の成分 V_(3,1) から来る部分。κ の重みの一次の部分は φ_22/18 なので (4/9) c_22(f) に等しい。書かれた順の外側の文 A と D が両端に、内側の文 B と C が真ん中に来るときに大きい。κ(f) = (4/9) c_22(f) + κ(P_(2,2) f)（二次の部分との和） | 今回（2026-12-14） | 位置の部分 |
| 一次の対比 | | first-order contrasts | 一次の成分を「文の一次・二次・三次の対比」×「番目の一次・二次・三次の対比」の9つの直交する基底で表したもの。文の二次 × 番目の二次 = 端の文が両端、中の文が真ん中 | 今回 | item_quad × pos_quad；polynomial coefficients |
| 文の一次・二次・三次の対比 | | the linear, quadratic and cubic contrasts over sentences A–D | 書かれた順の番号 1〜4 についての直交多項式の対比 | 今回 | item contrast |
| 番目の一次・二次・三次の対比 | | the linear, quadratic and cubic contrasts over the four places | 並べ方の番目 1〜4 についての直交多項式の対比。番目の二次 = 両端か真ん中か（逆順に対して対称） | 今回 | position contrast |

### 2-4. 文ごとの寄与（トークンごとの再計算）

| 言葉 | 記号 | 英語 | 意味 | 出どころ | 使わない言い方 |
| --- | --- | --- | --- | --- | --- |
| 文ごとの寄与 | ℓ_ω^(s)（2026-12-10） | per-sentence contribution | log P_l2r(x_π)（log P_r2l(x_π)）を、各文（トークン列として）のトークンの対数確率の和に分けたもの。4つの和の合計がもとの値。式：ℓ_ω^(s)(π) = (1/L)Σ_{k∈𝒦_s(π)} log p_{ω,k}(π)、ℓ_ω = Σ_s ℓ_ω^(s) | 今回 | 文ごとの分解、ブロックごと；block contribution |
| A 自身のトークン、ほかの文のトークン | | the tokens of sentence A; the tokens of the other sentences | A を両端に置く効果を文ごとの寄与に分けたときの、A のトークンの和の分と、B、C、D のトークンの和の分 | 今回 | ほか（単独で）；others |

### 2-5. 統計

| 言葉 | 記号 | 英語 | 意味 | 出どころ | 使わない言い方 |
| --- | --- | --- | --- | --- | --- |
| 因果 − 非因果の差 | | causal minus non-causal difference | 因果の文章の平均 − 非因果の文章の平均 | 今回 | 効果量；effect size |
| Welch の t 検定 | t | Welch's t-test | 因果 − 非因果の差の検定 | 一般 | |
| AUC | AUC | AUC | 因果の文章の値が非因果の文章の値より大きい確率（同点は半分）。前の論文の順位双列相関 r との関係 r = 2 AUC − 1 を方法の節に書く | 今回 | accuracy |
| 線形判別分析 | LDA | linear discriminant analysis (LDA) | — | 一般 | 判別（線形判別分析の意味で単独で）；discriminant（単独で） |
| 交差検証の AUC | | cross-validated AUC | 10分割 × 5回の交差検証で、当てはめに使っていない文章で求めた AUC の平均 | 今回 | CV AUC |
| 層別ブートストラップ | | stratified bootstrap | 因果の文章と非因果の文章を別々に復元抽出する。95% 区間 | 一般 | |
| 片側 Wilcoxon 順位和検定 | | one-sided Wilcoxon rank-sum test | コーパス群をまたぐ当てはめの検定 | 一般 | Mann–Whitney |
| コーパス群 | | corpus group | 沙川のコーパス（5つまとめて）、私たちのコーパス、ChatGPT のコーパスの3つ | 今回 | セット；corpus set |
| コーパス群をまたぐ当てはめ | | cross-group evaluation | 一つのコーパス群で LDA を当てはめ、ほかのコーパス群で AUC を求めること | 今回 | 持ち越し、hold-out；transfer, generalization |
| 文章を生成した大規模言語モデル | | the generating large language model | 書かれた文章を生成した大規模言語モデル（沙川のコーパスはコーパスごとに1つ。私たちのコーパスは Claude と Gemini、ChatGPT のコーパスは ChatGPT） | 今回 | 生成 LLM、生成者；generator, source model |
| 事前に決めた解析、探索 | | pre-specified analysis; exploratory analysis | 事前に決めた = 結果を見る前に手順と対比を決めた解析。探索 = 結果を見てから選んだ解析 | 今回 | pre-registered, confirmatory |

### 2-5b. 単語の重なり（言語モデルを使わない対照）

| 言葉 | 記号 | 英語 | 意味 | 出どころ | 使わない言い方 |
| --- | --- | --- | --- | --- | --- |
| 単語の重なり | J_ij（単語の集合は 𝒲_s、2026-12-10） | word overlap | 文の組ごとの、2つの文の単語の集合の Jaccard 指数。単語は小文字にした a–z の連なりで2文字以上、機能語を除く（pca24_overlap.R の定義）。式：J_ij = #(𝒲_i ∩ 𝒲_j) / #(𝒲_i ∪ 𝒲_j)（# は要素の数。本文では絶対値の記号。どちらにも単語がなければ0） | 今回 | 語彙の重なり、単語の一致；lexical overlap, word repetition |
| 重なりの対比 | κ_ov（2026-12-10） | overlap contrast | 書かれた順で続く組の単語の重なりの平均 − ほかの組の平均。言語モデルを使わず、書かれた文章だけから求める。式：κ_ov = ⅓(J_AB + J_BC + J_CD) − ⅓(J_AC + J_BD + J_AD) | 今回 | |
| 機能語 | | function word | 冠詞、前置詞、接続詞、代名詞、助動詞など。一覧は pca24_overlap.R の FUNCTION_WORDS | 一般 | stop word |
| Jaccard 指数 | | Jaccard index | 2つの集合の共通部分の大きさ ÷ 和集合の大きさ | 一般 | |
| 語形のまま、語尾を削った版 | | word forms; stemmed words | 単語の重なりの2つの版。語尾を削った版は -ing、-ed、-ies → -y、-es（s、x、z、ch、sh の後）、-s（-ss でない）を一つ削る | 今回 | |
| 重なりを除いた AUC | | AUC with the overlap contrast regressed out | 言語モデルの対比を、重なりの対比（コーパス群ごと）で回帰した残りの AUC | 今回 | |

### 2-6. 主成分分析

| 言葉 | 記号 | 英語 | 意味 | 出どころ | 使わない言い方 |
| --- | --- | --- | --- | --- | --- |
| 主成分分析 | PCA | principal component analysis (PCA) | 量（σ、Δ_block）・モデル・設定ごとに、その値があるすべての書かれた文章の並べ方のプロファイルで1回（2026-12-09 に直した）。並べ方ごとの平均を引くだけで、尺度はそろえない | 一般 | |
| 主成分、第 k 主成分 | PC1、PC2、… | principal component; PCk | — | 一般 | 軸；axis |
| 負荷量、得点 | | loading; score | 負荷量 = 主成分の24個の並べ方への重み。得点 = 各文章の主成分の値 | 一般 | |
| マハラノビス距離 | D | Mahalanobis distance D | 因果の文章と非因果の文章の平均の、まとめた群内共分散で測った距離（LDA と同じ基準） | 一般 | |
| 巡回の型 | γ（太字） | cyclic pattern | Δ_block の第4主成分の負荷量の形を固定した並べ方のプロファイル：ABCD、BCDA、CDAB、DABC で +1、その逆順で −1、ほかの16通りで0。巡回の対比は c = ⟨f, γ⟩（記号は 2026-12-09） | 今回 | 循環；cyclic mode |

### 2-7. 熱力学との対応

| 言葉 | 記号 | 英語 | 意味 | 出どころ | 使わない言い方 |
| --- | --- | --- | --- | --- | --- |
| frenesy | | frenesy | Maes の用語。基準の過程に対して測った経路の作用のうち、時間反転で対称な部分（2026-12-14 に「基準の過程に対して測った」を足した）。この論文では、並べ方のプロファイルの逆順に対して対称な部分との対応を述べるときだけ使う | 文献（Maes） | 動的活動；dynamical activity, traffic |
| 経路の作用 | | path-space action | Maes の用語。経路の確率の、基準の過程での確率に対する比の対数に負号を付けたもの（Prob[ω]/Prob_ref[ω] = e^{−A(ω)}）。時間反転で符号が変わる部分と変わらない部分（frenesy）に分かれる。この論文では frenesy を説明するときだけ使う（2026-12-14） | 文献（Maes） | |
| 基準の過程 | | reference process | Maes の用語。経路の作用を測る基準になる過程。この論文の並べ方のプロファイルには対応するものがない（2026-12-14） | 文献（Maes） | |
| 時間反転 | | time reversal | 確率熱力学の用語。この論文では、逆順が沙川の枠組みで時間反転にあたることを述べるときだけ使う | 今回 | time inversion |

### 2-8. 先行研究の量（議論の4節で使う、2026-12-14）

| 言葉 | 記号 | 英語 | 意味 | 出どころ | 使わない言い方 |
| --- | --- | --- | --- | --- | --- |
| シャッフル検定 | | shuffle test | 書かれた文章と、その文を無作為な並べ方にした文字列とを、モデルが見分けられるか（書かれた文章のほうに高い確率を与えるか）を調べる課題 | 文献（Barzilay と Lapata 2008、Laban ら 2021） | |
| パープレキシティ | | perplexity | トークンあたりの対数確率の符号を変えた指数 exp(−ℓ)。先行研究の量を述べるときだけ使う | 一般 | |
| Continuous Structure Rate | | Continuous Structure Rate | Cedro と Martens の量。文を無作為な並べ方にしたときのパープレキシティから書かれた文章のパープレキシティを引き、書かれた文章のパープレキシティで割ったもの（並べ方は1つ） | 文献（Cedro と Martens 2026） | |
