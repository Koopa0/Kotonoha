<h1><img src="assets/icon/app_icon.png" width="36" height="36" alt=""> 言の葉 · Kotonoha</h1>

[English](README.md) | 繁體中文 | [日本語](README.JP.md)

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat&logo=flutter&logoColor=white)](https://flutter.dev)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue?style=flat)](LICENSE)

離線優先的繁體中文日語主動學習 App，對齊《大家的日本語》與 JLPT N5–N4 核心課綱，收錄 **J1–J4 共 29 個單元**、**127 個文法重點**、**367 道實戰題組**與 **149 個動詞／形容詞活用詞庫**。

| 今日首頁 | 預習學習卡 | 主動輸出練習 | 課程路線 |
| :---: | :---: | :---: | :---: |
| <a href="screenshots/01-today.png"><img src="screenshots/01-today.png" width="205" alt="今日首頁：預習學習卡、暖身小練與快速切換課別"></a> | <a href="screenshots/02-learn.png"><img src="screenshots/02-learn.png" width="205" alt="預習學習卡：語感解析、振假名例句與避坑提醒"></a> | <a href="screenshots/03-drill.png"><img src="screenshots/03-drill.png" width="205" alt="主動輸出練習：基線對齊振假名與即時回饋"></a> | <a href="screenshots/04-course.png"><img src="screenshots/04-course.png" width="205" alt="課程路線：J1–J4 29 單元與全文搜尋"></a> |

*畫面截圖說明與重拍規範請見 [screenshots/README.md](screenshots/README.md)。*

## 核心特色

- **先預習、再小練、零考試壓力** — 每課以例句優先的**預習學習卡**開場（自動記憶頁碼），搭配振假名語音、避坑提醒與內嵌**互動活用實驗台／音變對照矩陣**，接著銜接 3 題微練習（約 1 分鐘）或 5 題暖身。
- **六大主動輸出題型與通勤安靜模式** — 助詞辨析、語境雙洞題（助詞＋動詞形態）、即時活用（單手點選／日文鍵盤／羅馬拼音預覽）、詞塊組句、點擊句段除錯，以及先開口回答再揭曉的聽力題（`1.0x` / `0.75x`），開啟**安靜模式**時不扣分。
- **29 課全開放與離線變形反查** — 自由標記學習狀態與跳級，內建 **6 大跨課混淆專練**（`は・が・も・の`、`と・ば・たら・なら`、受身／使役等），搜尋列支援直接輸入 `食べなかった`、`待たされました` 或羅馬拼音反查原形與活用表。
- **Material 3 和風工藝主題** — 提供**青磁和紙**、**京都藍染**、**朱紙暖墨**三套淺色／深色主題，搭配基線對齊振假名（全程顯示／點漢字才看／關閉）與語幹詞尾雙色高亮。
- **100% 離線本機儲存** — 無帳號、無廣告、無雲端追蹤；進度存於本機，支援單檔 JSON 匯出與 SHA-256 校驗還原。

<details>
<summary><strong>課程範圍一覽（J1–J4 · 共 29 課）</strong></summary>

| 階段 | 範圍 | 核心主題 |
| --- | --- | --- |
| **J1** | N5 L01–L05 | 名詞句、`こ・そ・あ` 距離系統、時間與 `ます` 形、移動助詞 |
| **J2** | N5 L06–L10 | 他動詞 `を`、動作場所 `で`、授受與道具、`い`/`な` 形容詞、好惡能力與存在句（`います`/`あります`） |
| **J3** | N5 L11–L20 | 數量詞、比較、欲求（`たい`/`ほしい`）、`て` 形、`ない` 形、辭書形、`た` 形與普通形 |
| **J4** | N5 L21–L25＋N4 核心 | 引用（`と思う`/`と言う`）、連體修飾、條件句（`と`/`たら`/`ば`/`なら`）、可能／意向／受身／使役、補助動詞與敬語 |

</details>

## 系統架構

Kotonoha 採用嚴格分層架構——Material 3 UI Views 與 `ChangeNotifier` ViewModels、純 Dart 活用引擎與 SRS Use Cases、單一真相來源 Repositories 與薄平台 Services，並透過 [`test/architecture/layer_guards_test.dart`](test/architecture/layer_guards_test.dart) 自動驗證依賴邊界。

完整分層與工程決策請見 [ARCHITECTURE.md](ARCHITECTURE.md)。

## 開始使用與驗證

### 環境需求

- Flutter `>=3.50.0`（Dart `>=3.14.0`）
- Android SDK 或 Xcode（用於實機編譯與安裝）

### 建置與檢查

```bash
flutter pub get
bash tool/check_license_headers.sh
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
flutter test
flutter build apk --release
```

## 授權

[MIT](LICENSE)。Klee One 字型：[SIL Open Font License 1.1](assets/fonts/OFL.txt)。
