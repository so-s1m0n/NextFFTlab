# NextFFT Lab

**v0.2.0 Research Preview** · [English](README.md)

2026年11月24日のプレプリント「The logarithmic exponent of finite Fourier transforms」を対象とする独立研究です。第2フェーズでは、Walsh–Hadamardに続く構成をコードで検証し、適用条件、実測コスト、未検証の範囲を記録しました。[固定版プレプリント](https://github.com/openai/math/blob/3344da59991ed94f9ba711217b29c1d760badfa6/preprints/The-logarithmic-exponent-of-finite-Fourier-transforms-November-24-2026/paper.pdf)

[第2フェーズ報告](docs/PHASE2_REPORT.md)から、[論文と検証の対応表・実行例](docs/CONSTRUCTION_MAP.md)と[再現手順](docs/REPRODUCIBILITY.md)へ進めます。公開済み版は [v0.1.0](https://github.com/so-s1m0n/NextFFTlab/releases/tag/v0.1.0)、[v0.2.0](https://github.com/so-s1m0n/NextFFTlab/releases/tag/v0.2.0)（プレリリース）です。main にはその後の研究と再現性改善を含みます。

## 最初の動作確認（Python 3.10以上）

```sh
python -m nextfft_lab.verify_components
```

リポジトリのルートで実行すると、追加依存関係をインストールせずに有限体上の10項目を厳密に検証できます。これは小規模な正当性確認であり、速度向上や論文全体の実装を意味しません。[英語の導入手順](README.md#try-the-exact-components-in-under-a-minute)と[コントリビューションガイド](CONTRIBUTING.md)も参照してください。

再現可能な計算結果の不一致に対する任意の有償AI支援診断（$5・1例）は[試験提供の詳細](https://github.com/so-s1m0n/NextFFTlab/issues/9)へ。通常のOSSバグ報告は無料です。

## 他言語との比較に使える共通検証データ

[JSON形式の厳密なテストデータ](fixtures/exact-vectors-v1.json)を公開しています。2種類の有限体に対し46件の既知解を定義し、関数の正当性を比較できます。NextFFTlab自身の有限体では23件を実際の実装で検証し、Goldilocks有限体は別の参照データです。[仕様・再現手順・外部利用の記録](docs/INTEROP.md)を参照してください。

## 第1フェーズのWHT研究

- **固定テンプレートの正当性。** 有限体 F₉₉₈₂₄₄₃₅₃ 上で行列ペンシル、小規模な Hermite 修復、共有ルーティングを検証しました。例外がゼロの固定テンプレートは、256要素の独立した512入力すべてで古典 Walsh–Hadamard と完全一致しました。例外を含む修復は、小規模な窓で別途検証しました。
- **性能測定。** 疎ルーティングとペンシルの短縮により、同じバッチで固定テンプレートは7.718秒から0.679秒になりました。同条件の古典 Walsh は0.0772秒でした。最適化後も8軸に対し1行あたり24回の軸変換が必要で、再帰の条件には達していません。
- **回路探索。** 探索範囲内の最良値は、H8で19二入力線形ゲート・共通スケール付き20算術演算、H16で共通スケール付き56算術演算でした。いずれも公開済みの比較基準と同じ値です。回路は有理数と有限体の両方で全基底を検証し、スケール復元は別に数えました。
- **未達事項。** 呼び出し数を削減する再帰テンプレート、一般長への再現、上流の Lean 形式証明のローカル検証は未完了です。

既知の結果の再現、NextFFTlab 独自の実装・測定、探索の否定的結果は[第1フェーズ報告](docs/FINAL_REPORT.md)にまとめています。

## テストの実行

Python 3.10以上が必要です。リポジトリのルートに作成した仮想環境で実行します。

```sh
python -m pip install -e '.[dev,research]'
python -m pytest -q
python -m nextfft_lab.bench --max-power 7 --repeats 2
```

`research` は `z3-solver==4.15.4.0` を追加します。`.[dev]` のみで Z3 を入れていない場合、Z3回帰テスト1件がスキップされます。研究用CIの `research-z3` は Z3 を導入し、そのテストの実行と合格を確認します。

## 再現手順と資料

- [依存関係・実行コマンド・生データの索引](docs/REPRODUCIBILITY.md)
- [開発ロードマップと論文の対応箇所](docs/ROADMAP.md)
- [最適化の測定](docs/OPTIMIZATION.md)と[公開済み回路に対する探索](docs/RECORD_SEARCH.md)

古典的な巡回DFT・NTTと、二進テンソル上の Walsh–Hadamard は別の変換です。NumPy/SciPy の複素数ベンチマークも別の算術領域で測定しています。

## ライセンス

NextFFTlab 独自のコードと文書は [MIT](LICENSE) です。Jacob Sussman の H8 回路に由来するデータ2件には [第三者著作物の表示](results/record-circuits/NOTICE.md)と [Apache-2.0](results/record-circuits/LICENSE-APACHE-2.0.txt) が適用されます。

## 第2フェーズの結果：一般長NTT・FFTと応用

[一般長研究計画・検証記録](docs/GENERAL_LENGTH_RESEARCH.md)では、原論文後半の補題の実行可能な検証と応用を扱います。占有ファイバーの借用と復元、Bostan–Schost補間との比較、小規模な拡大体での複数軸・多項式パッキングを検証しました。複素数版は測定済みの否定的結果を保持しています。節約型再帰と論文全体の再現は未達です。[自律開発プロトコル](docs/AGENT_RESEARCH_PROTOCOL.md)

標数0の検証では、Q(i) 上の素数5の座標分解と幅4の変形積が、独立した直接計算と厳密に一致しました。論文の構成から得た商環では、検証した打ち切り次数において変形積の実行時間が直接法の約7倍でした。[測定結果と再現手順](docs/PRIME5_DEFORMATION_A3.md) · [論文と実装の対応表・実行例](docs/CONSTRUCTION_MAP.md)

- [構成と検証の対応表](docs/CONSTRUCTION_MAP.md)で、補題の依存関係、実行例、測定生データ、未検証事項を追えます。
- [Lean監査](docs/LEAN_FOURIER_AUDIT.md)には、固定版の定理・仮定・公理の許可リストと、ローカル検証が依存解決で停止した理由を記録しています。
- [節約型再帰の成立条件](docs/RECURSION_GATE.md)と[せん断・部分集合演算への応用](docs/SHEAR_WORD.md)では、必要な呼び出し数と、条件付きで改善できる処理を示します。
