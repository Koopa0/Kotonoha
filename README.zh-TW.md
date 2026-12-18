<h1><img src="assets/icon/app_icon.png" width="36" height="36" alt=""> 言の葉 · Kotonoha</h1>

[English](README.md) | 繁體中文 | [日本語](README.JP.md)

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat&logo=flutter&logoColor=white)](https://flutter.dev)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue?style=flat)](LICENSE)

離線優先的繁體中文日語主動學習 App，對齊《大家的日本語》與 JLPT N5–N4 核心課綱，收錄 **J1–J4 共 29 個單元**、**127 個文法重點**、**375 道實戰題組**、**149 個動詞／形容詞活用詞庫**與 **112 筆標準錯誤標籤（`pitfalls.json`）**。

無帳號、無遙測、無廣告，支援 **Android**、**iOS**、**macOS** 與 **Web（Wasm）**。

## 畫面預覽

### 桌面／Web 工作台

<p align="center">
  <a href="screenshots/05-desktop-today.png"><img src="screenshots/05-desktop-today.png" width="840" alt="桌面今日工作台：四大導覽側欄、單一焦點學習卡與即時例句"></a>
</p>

| 課程 Master-Detail 雙窗格（`/#/course/L14`） | 練習主頁與離線教具 |
| :---: | :---: |
| <a href="screenshots/06-desktop-course.png"><img src="screenshots/06-desktop-course.png" width="415" alt="桌面課程雙窗格：左側 J1–J4 課表與右側常駐 L14 句型骨架"></a> | <a href="screenshots/07-desktop-practice.png"><img src="screenshots/07-desktop-practice.png" width="415" alt="桌面練習主頁：主動輸出、6 組跨課混淆專練與離線視覺教具"></a> |

### 手機版

| 今日首頁 | 預習學習卡 | 主動輸出練習 | 課程路線 |
| :---: | :---: | :---: | :---: |
| <a href="screenshots/01-today.png"><img src="screenshots/01-today.png" width="205" alt="今日首頁：預習學習卡、暖身小練與快速切換課別"></a> | <a href="screenshots/02-learn.png"><img src="screenshots/02-learn.png" width="205" alt="預習學習卡：語感解析、振假名例句與常見避坑提醒"></a> | <a href="screenshots/03-drill.png"><img src="screenshots/03-drill.png" width="205" alt="主動輸出練習：基線對齊振假名與即時回饋"></a> | <a href="screenshots/04-course.png"><img src="screenshots/04-course.png" width="205" alt="課程路線：J1–J4 29 單元與全文搜尋"></a> |

*截圖規格與重拍方式請見 [screenshots/README.md](screenshots/README.md)。*

## 核心特色

- **例句優先的預習學習卡**：每課以無多餘框線的和紙卡片開場（自動記憶頁碼），搭配振假名語音、避坑提醒、可收合語感筆記與內嵌**互動活用實驗台／音變對照矩陣**，銜接 5 題暖身或 1 分鐘 3 題微練習。
- **單手雙區操練舞台（六大題型＋安靜模式）**：題目浮現於上方，選項、輸入與回饋集中於下方拇指區；涵蓋助詞辨析、語境雙洞題、即時活用（點選／日文鍵盤／羅馬拼音預覽）、詞塊組句、點擊除錯，以及先開口再揭曉的聽力題（常速／慢速），**安靜模式**會自動略過不計分。
- **29 課全開放與離線動詞反查**：自由瀏覽 J1–J4 課綱，從**練習**主頁開啟 **6 組跨課對照專練**（`は・が・も・の`、`と・ば・たら・なら`、受身／使役等），或透過 `⌘K` / `Ctrl+K` 離線反查變形（`食べなかった`、`待たされました` 或羅馬拼音）。
- **和紙工藝主題與無障礙設計**：提供**青磁和紙**、**藍染和紙**、**朱紙暖墨**三套淺／深色主題（亮色關鍵色調校至 WCAG AA 對比）、基線對齊振假名（常開／點漢字顯示／關閉）、減少動態效果支援（`disableAnimationsOf`）與讀屏語意標記。
- **離線教具與單檔備份**：內建**に・で・へ・と 空間圖解**、**時鐘與月曆音變盤**、Web 網址路由（`/#/course/L14`）、全域設定（`⌘,` / `Ctrl+,`）、文字選取複製，以及附 SHA-256 校驗的單檔 JSON 進度匯出／還原。

<details>
<summary><strong>課程範圍一覽（J1–J4 · 共 29 課）</strong></summary>

| 階段 | 範圍 | 核心主題 |
| --- | --- | --- |
| **J1** | N5 L01–L05 | 名詞句、`こ・そ・あ` 距離系統、時間與 `ます` 形、移動助詞 |
| **J2** | N5 L06–L10 | 他動詞 `を`、動作場所 `で`、授受與道具、`い`/`な` 形容詞、好惡能力與存在句（`います`/`あります`） |
| **J3** | N5 L11–L20 | 數量詞、比較、欲求（`たい`/`ほしい`）、`て` 形、`ない` 形、辭書形、`た` 形與普通形 |
| **J4** | N5 L21–L25＋N4 核心 | 引用（`と思う`/`と言う`）、連體修飾、條件句（`と`/`たら`/`ば`/`なら`）、可能／意向／受身／使役、補助動詞與敬語 |

</details>

## 快速開始

### 環境需求

- Flutter `>=3.50.0`（Dart `>=3.14.0`）
- JDK 17 或 21（Android Gradle 9.9.4 使用）
- Android SDK、Xcode（iOS / macOS 編譯用）或現代瀏覽器（Web）

### 檢查與測試

```bash
flutter pub get
bash tool/check_license_headers.sh
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos --fatal-warnings
flutter test
KOTONOHA_RUN_OS_PARTIAL=1 bash tool/run_os_partial_probe.sh
bash tool/check_test_report_gate.sh
```

### 建置

```bash
flutter build apk --release
flutter build web --wasm --web-content-hash --release
flutter build macos --release
```

## 系統架構

Kotonoha 採用嚴格分層架構——Material 3 UI Views 與 `ChangeNotifier` ViewModels、純 Dart 活用引擎與 SRS Use Cases、單一真相來源 Repositories（含 `SerialJsonStore` 序列化佇列與損壞 JSON 隔離）與薄平台 Services，並透過 [`test/architecture/layer_guards_test.dart`](test/architecture/layer_guards_test.dart) 自動驗證依賴邊界。

完整邊界與 `assets/curriculum/pitfalls.json` 設計請見 [ARCHITECTURE.md](ARCHITECTURE.md)。

## 已知限制

- **Web 語音與快取策略**：`web/_headers` 已設定 `COOP: same-origin` / `COEP: credentialless` 供 `skwasm` 使用並對雜湊檔案開啟 `immutable`；未啟用自訂 Service Worker 或本機 CanvasKit，`KleeOne` 字型未子集化（約 `16.8 MiB`）。
- **上游套件與框架限制**：`flutter_tts 4.2.5`（pub.dev 最新版）尚未提供 macOS SPM `Package.swift` 且仍套用舊 `kotlin-android`，需維持 `android.builtInKotlin=false`；`android.newDsl=false` 則待 Flutter 完成 AGP 9 遷移（`flutter/flutter#180137`）。
- **macOS 通用二進位**：Release 建置維持 universal（`arm64` + `x86_64`），與預設 `macos-15` CI 保持一致。

## 授權

[MIT](LICENSE)。Klee One 字型：[SIL Open Font License 1.1](assets/fonts/OFL.txt)。
