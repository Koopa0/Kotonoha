<h1><img src="assets/icon/app_icon.png" width="36" height="36" alt=""> 言の葉 · Kotonoha</h1>

[English](README.md) | [繁體中文](README.zh-TW.md) | 日本語

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat&logo=flutter&logoColor=white)](https://flutter.dev)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue?style=flat)](LICENSE)

繁体字中国語話者向けのオフライン優先・能動アウトプット型日本語学習アプリです。『みんなの日本語』および JLPT N5–N4 の重要文法に沿った **全 29 課（J1–J4）**・**127 文法項目**・**367 問の演習**・**149 語の活用語彙**を収録しています。

## 学習フローと主な機能

- **予習カードから始める安心設計**：
  - 各課は例文ファーストの**予習学習カード（閲覧位置を自動保存）**から始まり、ふりがな＆音声付きの例文・誤用ポイントを確認し、必要に応じて詳細解説を展開できます。活用課には**インタラクティブ活用ラボ＆音便対照マトリクス（伏せ字リコール対応）**を内蔵しています。
  - 予習後は**3 問マイクロ演習（約 1 分）**または**5 問ウォームアップ**へ移行。6 種の**課横断・混同ポイント集中パック**やオフライン**活用逆引き検索**（例：`食べなかった`・`待たされました`）も利用できます。
- **J1–J4 全 29 課（ロックなし・即時検索対応）**：
  - **J1（N5 L01–L05）**：名詞文・こ/そ/あ・時間表現・ます形・移動の助詞。
  - **J2（N5 L06–L10）**：他動詞「を」・場所「で」・授受・い/な形容詞・好悪/可能/存在文。
  - **J3（N5 L11–L20）**：助数詞・比較・願望・て形/ない形/辞書形/た形・普通形。
  - **J4（N5 L21–L25＋N4 核心）**：引用・連体修飾・条件表現・可能/意向/受身/使役・補助動詞・敬語。
  - Material 3 の**横断検索**で課・文法項目・動詞（例：`て形`、`食べる`）から学習カードや活用表へ直接ジャンプできます。
- **6 つのアウトプット演習と静穏モード**：助詞選択、**文脈ダブル穴埋め（助詞＋動詞活用）**、即時活用（片手タップ／日本語入力／ローマ字変換プレビュー）、語順並び替え（自然な別語順を許容）、誤用デバッグ、**発話先行型**の聞き取り応答。音声オフで学習できる静穏モードも搭載しています。
- **3 種の和風カラーテーマと美しいふりがな**：Material 3 ベースで**青磁和紙**・**京都藍染**・**朱紙暖墨**のライト／ダーク各テーマを用意。ベースラインを揃えたふりがな表示切替に対応しています。
- **完全オフライン＆ローカルバックアップ**：アカウント不要・広告なし。学習記録は端末に保存され、SHA-256 検証付きの単一 JSON ファイルで書き出し・復元できます。

## スクリーンショット

UI は繁体字中国語と日本語で表示されます（Pixel 7 実機キャプチャ）：

<p align="center">
  <a href="screenshots/01-today.png"><img src="screenshots/01-today.png" width="220" alt="今日タブ：予習カードとウォームアップ"></a>
  <a href="screenshots/02-learn.png"><img src="screenshots/02-learn.png" width="220" alt="学習カード：文法解説とふりがな付き例文"></a>
  <a href="screenshots/03-drill.png"><img src="screenshots/03-drill.png" width="220" alt="演習画面：助詞・活用・並び替え・誤用修正"></a>
  <a href="screenshots/04-course.png"><img src="screenshots/04-course.png" width="220" alt="コース一覧：J1–J4 全 29 課と横断検索"></a>
</p>

## 開発と検証

Flutter `>=3.50.0`（Dart `>=3.14.0`）が必要です：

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
