<h1><img src="assets/icon/app_icon.png" width="36" height="36" alt=""> 言の葉 · Kotonoha</h1>

[English](README.md) | [繁體中文](README.zh-TW.md) | 日本語

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat&logo=flutter&logoColor=white)](https://flutter.dev)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue?style=flat)](LICENSE)

繁体字中国語話者向けのオフライン優先・能動アウトプット型日本語学習アプリです。『みんなの日本語』および JLPT N5–N4 の重要文法に沿った **全 29 課（J1–J4）**・**127 文法項目**・**375 問の演習**・**149 語の活用語彙**・**112 件の標準誤用タグ（`pitfalls.json`）**を収録しています。

アカウント不要・広告なし・完全ローカル動作。**Android** / **iOS** / **macOS** / **Web（Wasm）** に対応しています。

## スクリーンショット

### デスクトップ／Web スタジオ

<p align="center">
  <a href="screenshots/05-desktop-today.png"><img src="screenshots/05-desktop-today.png" width="840" alt="デスクトップ今日画面：4 タブサイドバーとフォーカスカード"></a>
</p>

| コース 2 ペイン（`/#/course/L14`） | 練習ハブ＆オフライン教材 |
| :---: | :---: |
| <a href="screenshots/06-desktop-course.png"><img src="screenshots/06-desktop-course.png" width="415" alt="デスクトップコース画面：左の J3 リストと右の L14 詳細インスペクタ"></a> | <a href="screenshots/07-desktop-practice.png"><img src="screenshots/07-desktop-practice.png" width="415" alt="デスクトップ練習ハブ：6 種の対照パックと空間・時計ラボ"></a> |

### モバイル

| 今日 | 学習カード | 演習画面 | コース一覧 |
| :---: | :---: | :---: | :---: |
| <a href="screenshots/01-today.png"><img src="screenshots/01-today.png" width="205" alt="今日タブ：予習カードとウォームアップ"></a> | <a href="screenshots/02-learn.png"><img src="screenshots/02-learn.png" width="205" alt="学習カード：文法解説とふりがな付き例文"></a> | <a href="screenshots/03-drill.png"><img src="screenshots/03-drill.png" width="205" alt="演習画面：助詞・活用・並び替え・誤用修正"></a> | <a href="screenshots/04-course.png"><img src="screenshots/04-course.png" width="205" alt="コース一覧：J1–J4 全 29 課と横断検索"></a> |

*UI は繁体字中国語と日本語で表示されます。キャプチャ手順は [screenshots/README.md](screenshots/README.md) を参照してください。*

## 主な特徴

- **例文ファーストの学習カード**：閲覧位置を自動保存する和紙カードに、ふりがな音声・誤用ポイント・開閉式ノート・**インタラクティブ活用ラボ＆音便対照マトリクス**を備え、5 問ウォームアップや 3 問マイクロ演習へスムーズに繋がります。
- **片手 2 ゾーン演習ステージ（6 種＋静穏モード）**：上部に設問、下部に操作・解説を集約。助詞選択、文脈ダブル穴埋め、即時活用（タップ／日本語入力／ローマ字プレビュー）、語順並び替え、誤用デバッグ、発話先行型の聞き取り応答（通常／低速）と**静穏モード**を搭載。
- **全 29 課ロックなし＆活用逆引き**：J1–J4 を自由に移動し、**練習**タブの **6 種の課横断対照パック**や `⌘K` / `Ctrl+K` のオフライン活用逆引き（`食べなかった`、`待たされました`、ローマ字）を利用できます。
- **和紙テーマ＆アクセシビリティ**：**青磁和紙**・**藍染和紙**・**朱紙暖墨**のライト／ダーク各テーマで WCAG AA コントラストを調整。ベースライン揃えのふりがな切替（常時／タップで表示／オフ）、`disableAnimationsOf` 対応、スクリーンリーダー向けセマンティクスを備えます。
- **オフライン教材＆バックアップ**：**に・で・へ・と空間図解**、**時計・カレンダー音便ラボ**、Web ハッシュルーティング（`/#/course/L14`）、グローバル設定（`⌘,` / `Ctrl+,`）、選択コピー、SHA-256 検証付き JSON バックアップに対応。

<details>
<summary><strong>収録カリキュラム（J1–J4 · 全 29 課）</strong></summary>

| ステージ | 範囲 | 主なトピック |
| --- | --- | --- |
| **J1** | N5 L01–L05 | 名詞文、`こ・そ・あ`、時間表現、`ます` 形、移動の助詞 |
| **J2** | N5 L06–L10 | 他動詞 `を`、場所 `で`、授受、`い`/`な` 形容詞、好悪・可能・存在文（`います`/`あります`） |
| **J3** | N5 L11–L20 | 助数詞、比較、願望（`たい`/`ほしい`）、`て` 形、`ない` 形、辞書形、`た` 形、普通形 |
| **J4** | N5 L21–L25＋N4 核心 | 引用（`と思う`/`と言う`）、連体修飾、条件表現（`と`/`たら`/`ば`/`なら`）、可能・意向・受身・使役、補助動詞、敬語 |

</details>

## クイックスタート

### 前提環境

- Flutter `>=3.50.0`（Dart `>=3.14.0`）
- JDK 17 または 21（Android Gradle 9.9.4 用）
- Android SDK、Xcode（iOS / macOS ビルド用）、またはモダンブラウザ（Web 用）

### 検証

```bash
flutter pub get
bash tool/check_license_headers.sh
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
flutter test
KOTONOHA_RUN_OS_PARTIAL=1 bash tool/run_os_partial_probe.sh
bash tool/check_test_report_gate.sh
```

### ビルド

```bash
flutter build apk --release
flutter build web --wasm --web-content-hash --release
flutter build macos --release
```

## アーキテクチャ

Material 3 の UI Views / `ChangeNotifier` ViewModels、純 Dart の活用エンジン＆SRS ユースケース、Repositories（`SerialJsonStore` による直列書き込み＆破損 JSON 隔離）、プラットフォーム Services の厳密なレイヤー構成を採用し、[`test/architecture/layer_guards_test.dart`](test/architecture/layer_guards_test.dart) で依存境界を自動検証しています。

詳細は [ARCHITECTURE.md](ARCHITECTURE.md) を参照してください。

## 既知の制約

- **Web 音声・キャッシュ**：`web/_headers` で `skwasm` 用の `COOP: same-origin` / `COEP: credentialless` とハッシュ済みアセットの `immutable` キャッシュを設定しています。カスタム Service Worker やローカル CanvasKit バンドルは無効、`KleeOne` フォントは未サブセット（約 `16.8 MiB`）です。
- **上流プラグイン制約**：`flutter_tts 4.2.5`（pub.dev 最新）は macOS SPM の `Package.swift` 未対応かつ旧 `kotlin-android` を適用しているため `android.builtInKotlin=false` が必要です。`android.newDsl=false` は Flutter 側の AGP 9 移行完了待ちです（`flutter/flutter#180137`）。
- **macOS ユニバーサルバイナリ**：デフォルトの `macos-15` CI に合わせ `arm64` + `x86_64` のユニバーサル構成を維持しています。

## ライセンス

[MIT](LICENSE)。Klee One フォント：[SIL Open Font License 1.1](assets/fonts/OFL.txt)。
