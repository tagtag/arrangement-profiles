# 修正表（再計算や解析の追加ごとに1件）

再計算や解析の追加のたびに1件を足す。書くこと：何をしたか、どの表のどの数値が変わったか（`Rscript paper/compare_tables.R --show` の出力から）、変わった値を引用していた箇所と、それぞれの処理（書き直し・確認済み・削除）。数値のマクロができてからは、影響を受けた主張の一覧は検査が出す。

## R1　2026-12-07　表の書き方の固定と、乱数を使う解析での文章の並べ方

何をしたか：

- 表の数値を有効数字10桁に丸め、生成元と入力ファイルの並べ方をバイト順にした。計算機の違いで、最後の桁と行の順が変わっていたため。
- `pca24_cyclic.R` と `pca24_sigma_direction.R` で、読み込んだ直後に文章を「コーパス|種類|番号」のバイト順に並べるようにした。交差検証の分割とブートストラップの再標本が行の位置で決まり、行の順が入力ファイルの並べ方で変わっていたため。

何が変わったか（化研 fe1 で全手順を走らせ直し、コミット済みの表と比べた）：

- 36個の表のうち33個は、並び順と丸めの桁だけ（ORDER 12、DIGITS 21）。
- 数値が変わったのは3つの表：`out/sigma_direction/isotypic.tsv` の交差検証の AUC（最大 0.010）、`out/sigma_direction/sym_anti.tsv` の交差検証の AUC（最大 0.005）、`out/cyclic/cyclic_contrast.tsv` のブートストラップの95%区間の両端（最大 0.007）。
- 交差検証でない AUC、D、t、p、コーパス群をまたぐ当てはめは変わらない。

引用の直し：

| 場所 | 前 | 後 | 処理 |
|---|---|---|---|
| README.md（`pca24_sigma_direction.R` の結果）：Qwen3-4B ① の全体の交差検証の AUC | 0.759 | 0.758 | 書き直し |
| paper/outline.md の C8：同じ値 | 0.759 | 0.758 | 書き直し |
| まとめの文書（S_4 の成分の段落）：同じ値と、[3,1] だけの交差検証の AUC | 0.759、0.600 | 0.758、0.599 | 書き直し |
| Qwen3-4B ① の [2,1,1] だけの交差検証の AUC（README、outline、まとめの文書） | 0.746 | 0.746（0.7463 → 0.7464） | 確認済み |
| bert-base の σ の24通りの平均だけの交差検証の AUC（README、まとめの文書、claude/σの判別成分の規則性.md） | 0.657 | 0.657（0.6569 → 0.6571） | 確認済み |

引用している値のほかの一致（README、outline、まとめの文書で変わった値と同じ3桁の数）は、すべて変わっていない表（PCA の要約、cyclic_dirs、meanlogp、arlogp、overlap）の値だった。

主張への影響：なし。変わったのは小数3桁目までで、どの主張の向きも変わらない。

## R2　2026-12-07　数値のマクロを作ったときに見つかった引用の誤り

何をしたか：

- `paper/numbers_spec.tsv`（207個の数）と `paper/make_numbers.R` を作り、あらすじの「値」の列を `\V{名前}` に置き換えた。言葉を支える条件（「9通りすべて負」「区間がすべて正」など）も仕様に書いた。
- `pca24_cyclic.R` の表も有効数字10桁に丸めるようにした（この4つの表だけ丸めていなかった）。

何が変わったか：表の数値は変わらない（cyclic の4つの表は丸めた桁だけ）。

引用の直し：

| 場所 | 前 | 後 | 処理 |
|---|---|---|---|
| README.md（単語の重なり、自己回帰モデル）、outline の C28、claude/σの判別成分の規則性.md：巡回の対比の、重なりを除いた後の AUC（自己回帰モデル5つの範囲） | 0.588〜0.700（z 6.6〜14.7） | 0.587〜0.702（z 6.6〜14.8） | 書き直し。語尾を削った版の行を引いていた（ほかはすべて語形のままの版） |
| outline の C23：bert-base の巡回の対比の AUC の範囲 | 0.50〜0.54 | 0.500〜0.535 | 書き直し。0.5346 を 0.54 と丸めていた |
| outline の C18：σ の続く組の対比の AUC | 0.48 | 0.480、0.475 | 桁をそろえた |

主張への影響：なし。


## R3　2026-12-16　ログに書くパスを、リポジトリからの相対パスにした

何をしたか：

- 11のスクリプト（`pca24_arlogp.R`、`pca24_check_delta1.R`、`pca24_cyclic.R`、`pca24_cyclic_dirs.R`、`pca24_identities.R`、`pca24_meanlogp.R`、`pca24_overlap.R`、`pca24_sigblk_check.R`、`pca24_sigblk_decomp.R`、`pca24_sigma_direction.R`、`pca24_sigma_l2r_r2l.R`）で、ログに書く入力のパスをリポジトリからの相対パスにし、リポジトリの絶対パスの行を消した。ログに計算機のホームのパスが残り、匿名の補足資料に入れられなかったため。
- この11のステップを `Rscript paper/run_step.R stale` で走らせ直した（化研 fe1）。

何が変わったか：出力の表はすべてバイト単位で変わらない。変わったのはログ（`log.txt`、`check.txt`、`decomp_log.txt`、`check_delta1.txt`）、PDF の図（作成日時）、記録（`out/STAMPS/`）と、`paper/numbers.tex` の注釈のうち、数を読む5つのログの md5 の行だけ。数は変わらない（`paper/numbers_values.tsv` は同じ）。

引用の直し：なし。

主張への影響：なし。方法の節で、これらのスクリプトの checksum を記録している段落は、変わったのがログに書く行だけであることを確かめて印を付け替えた（下の「段落の印の付け替え」）。


## 段落の印の付け替え

読み直して文がまだ正しいことを確かめたあと、paper/stamp.R で付け替えた印（日付、段落、主張や出典、前 → 後、メモ）。

- 2026-12-14 sec_methods.tex:155–182：src R/pca24_identities.R algebra_rows @35b2e3ef → @4ff8fec2（pca24_identities.R algebra_rows gained the check of kappa = (4/9) c_22 + kappa(P_(2,2) f); the paragraph is unchanged）
- 2026-12-14 sec_methods.tex:184–199：src R/pca24_identities.R algebra_rows @35b2e3ef → @4ff8fec2（pca24_identities.R algebra_rows gained the check of kappa = (4/9) c_22 + kappa(P_(2,2) f); the paragraph is unchanged）
- 2026-12-14 sec_methods.tex:155–182：src R/pca24_identities.R algebra_rows @4ff8fec2 → @8ab2af4d（pca24_identities.R algebra_rows gained the single-shuffle check of Section 4 (claim D3); the paragraphs are unchanged）
- 2026-12-14 sec_methods.tex:184–199：src R/pca24_identities.R algebra_rows @4ff8fec2 → @8ab2af4d（pca24_identities.R algebra_rows gained the single-shuffle check of Section 4 (claim D3); the paragraphs are unchanged）
- 2026-12-14 sec_methods.tex:377–392：src R/pca24_identities.R algebra_rows @4ff8fec2 → @8ab2af4d（pca24_identities.R algebra_rows gained the single-shuffle check of Section 4 (claim D3); the paragraphs are unchanged）
- 2026-12-16 sec_methods.tex:78–88：src R/pca24_arlogp.R main_ar @54f9360a → @d6781777（the scripts write paths relative to the repository into their logs (R3); the paragraph is unchanged）
- 2026-12-16 sec_methods.tex:230–244：src R/pca24_sigma_direction.R - @97e3eda5 → @5b43bb62（the scripts write paths relative to the repository into their logs (R3); the paragraph is unchanged）
- 2026-12-16 sec_methods.tex:246–268：src R/pca24_sigma_direction.R - @97e3eda5 → @5b43bb62（the scripts write paths relative to the repository into their logs (R3); the paragraph is unchanged）
- 2026-12-16 sec_methods.tex:297–308：src R/pca24_sigma_direction.R - @97e3eda5 → @5b43bb62（the scripts write paths relative to the repository into their logs (R3); the paragraph is unchanged）
- 2026-12-16 sec_methods.tex:310–317：src R/pca24_sigma_direction.R - @97e3eda5 → @5b43bb62（the scripts write paths relative to the repository into their logs (R3); the paragraph is unchanged）
- 2026-12-16 sec_methods.tex:339–346：src R/pca24_cyclic.R - @3e0d6874 → @f856668b（the scripts write paths relative to the repository into their logs (R3); the paragraph is unchanged）
- 2026-12-16 sec_methods.tex:361–375：src R/pca24_meanlogp.R - @12140c37 → @34d0d9af（the scripts write paths relative to the repository into their logs (R3); the paragraph is unchanged）
- 2026-12-16 sec_methods.tex:516–528：src R/pca24_sigma_direction.R - @97e3eda5 → @5b43bb62（the scripts write paths relative to the repository into their logs (R3); the paragraph is unchanged）
- 2026-12-16 sec_appendix.tex:5–8：src R/pca24_overlap.R - @d4805ec1 → @921c5b5a（the scripts write paths relative to the repository into their logs (R3); the paragraph is unchanged）
