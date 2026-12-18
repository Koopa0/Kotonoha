<h1><img src="assets/icon/app_icon.png" width="36" height="36" alt=""> 言の葉 · Kotonoha</h1>

[English](README.md) | [繁體中文](README.zh-TW.md) | 日本語

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat&logo=flutter&logoColor=white)](https://flutter.dev)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue?style=flat)](LICENSE)

繁体字中国語話者向けのオフライン優先・能動アウトプット型日本語学習アプリです。『みんなの日本語』および JLPT N5–N4 の重要文法に沿った **全 29 課（J1–J4）**・**127 文法項目**・**367 問の演習**・**149 語の活用語彙**を収録しています。

| 今日 | 学習カード | 演習画面 | コース一覧 |
| :---: | :---: | :---: | :---: |
| <a href="screenshots/01-today.png"><img src="screenshots/01-today.png" width="205" alt="今日タブ：予習カードとウォームアップ"></a> | <a href="screenshots/02-learn.png"><img src="screenshots/02-learn.png" width="205" alt="学習カード：文法解説とふりがな付き例文"></a> | <a href="screenshots/03-drill.png"><img src="screenshots/03-drill.png" width="205" alt="演習画面：助詞・活用・並び替え・誤用修正"></a> | <a href="screenshots/04-course.png"><img src="screenshots/04-course.png" width="205" alt="コース一覧：J1–J4 全 29 課と横断検索"></a> |

*UI は繁体字中国語と日本語で表示されます。キャプチャ手順は [screenshots/README.md](screenshots/README.md) を参照してください。*

## 主な特徴

- **予習カードから始める安心設計** — 各課は例文ファーストの**学習カード**（閲覧位置を自動保存）から始まり、ふりがな音声・誤用ポイント・**インタラクティブ活用ラボ＆音便対照マトリクス**を確認後、3 問マイクロ演習（約 1 分）または 5 問ウォームアップへ進めます。
- **6 つのアウトプット演習と静穏モード** — 助詞選択、文脈ダブル穴埋め（助詞＋動詞活用）、即時活用（片手タップ／日本語入力／ローマ字変換プレビュー）、語順並び替え、誤用デバッグ、発話先行型の聞き取り応答（`1.0x` / `0.75x`）。音声オフの**静穏モード**にも対応しています。
- **全 29 課ロックなし＆オフライン逆引き検索** — 学習状況を自由に切り替えられ、**6 種の混同ポイント集中パック**（`は・が・も・の`、`と・ば・たら・なら`、受身・使役など）や、`食べなかった`・`待たされました`・ローマ字からの活用逆引き検索を搭載しています。
- **Material 3 和風テーマ＆ふりがな設計** — **青磁和紙**・**京都藍染**・**朱紙暖墨**のライト／ダーク各テーマに加え、ベースラインを揃えたふりがな表示切替（常時／タップで表示／オフ）と語幹・語尾ハイライトを備えています。
- **完全オフライン＆ローカル保存** — アカウント不要・広告なし・トラッキングなし。学習記録は端末に保存され、SHA-256 検証付きの単一 JSON ファイルでバックアップ・復元できます。

<details>
<summary><strong>収録カリキュラム（J1–J4 · 全 29 課）</strong></summary>

| ステージ | 範囲 | 主なトピック |
| --- | --- | --- |
| **J1** | N5 L01–L05 | 名詞文、`こ・そ・あ`、時間表現、`ます` 形、移動の助詞 |
| **J2** | N5 L06–L10 | 他動詞 `を`、場所 `で`、授受、`い`/`な` 形容詞、好悪・可能・存在文（`います`/`あります`） |
| **J3** | N5 L11–L20 | 助数詞、比較、願望（`たい`/`ほしい`）、`て` 形、`ない` 形、辞書形、`た` 形、普通形 |
| **J4** | N5 L21–L25＋N4 核心 | 引用（`と思う`/`と言う`）、連体修飾、条件表現（`と`/`たら`/`ば`/`なら`）、可能・意向・受身・使役、補助動詞、敬語 |

</details>

## アーキテクチャ

Material 3 の UI Views / `ChangeNotifier` ViewModels、純 Dart の活用エンジン＆SRS ユースケース、Repositories、プラットフォーム Services の厳密なレイヤー構成を採用し、[`test/architecture/layer_guards_test.dart`](test/architecture/layer_guards_test.dart) で依存境界を自動検証しています。

詳細は [ARCHITECTURE.md](ARCHITECTURE.md) を参照してください。

## 開発と検証

### 前提環境

- Flutter `>=3.50.0`（Dart `>=3.14.0`）
- Android SDK または Xcode（実機ビルド用）

### ビルドとテスト

```bash
flutter pub get
bash tool/check_license_headers.sh
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
flutter test
flutter build apk --release
```

## ライセンス

[MIT](LICENSE)。Klee One フォント：[SIL Open Font License 1.1](assets/fonts/OFL.txt)。
