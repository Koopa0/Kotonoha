<h1><img src="assets/icon/app_icon.png" width="36" height="36" alt=""> 言の葉 · Kotonoha</h1>

[English](README.md) | 繁體中文 | [日本語](README.JP.md)

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat&logo=flutter&logoColor=white)](https://flutter.dev)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue?style=flat)](LICENSE)

離線優先的繁體中文日語主動學習 App，對齊《大家的日本語》與 JLPT N5–N4 核心課綱，收錄 **J1–J4 共 29 個單元**、**127 個文法重點**、**358 道實戰題組**與 **149 個分級動詞／形容詞活用詞庫**。

## 學習流程與核心設計

- **先預習、再小練、隨時複習**：
  - **預習學習卡**：每課拆成滑動式學習卡，包含語感解析、2 句帶振假名與語音朗讀的例句、中文母語者常錯提醒；進入活用相關課別時，直接內嵌**互動活用實驗台**，點選詞彙與目標形態即時觀察語幹與音變詞尾。
  - **5 題暖身練習 & 輕鬆複習**：看完學習卡即可直接小練 5 題；首頁也提供 6 題跨課輕鬆複習、自選形態的**動詞活用衝刺**，以及課程詳細頁中的**全課測驗**。
- **J1–J4 29 課全開放（不硬鎖進度）**：
  - **J1（N5 L01–L05）**：名詞句、こ・そ・あ 距離系統、時間與ます形、移動助詞。
  - **J2（N5 L06–L10）**：他動詞を、動作場所で、授受與道具、い/な形容詞、好惡能力與存在句。
  - **J3（N5 L11–L20）**：數量詞、比較、欲求、て形・ない形・辭書形・た形與普通形。
  - **J4（N5 L21–L25＋N4 核心）**：引用、連體修飾、授受、條件比較、可能／意向／受身／使役、補助動詞與敬語。
  - 內建 Material 3 **全文即時搜尋**：輸入課別、文法關鍵字或動詞（如 `て形`、`食べる`、`L14`），直接跳轉對應學習卡或即時開啟該詞的完整活用表。
- **五大主動輸出題型**：助詞辨析、動詞／形容詞即時活用（支援單手點選與日文鍵盤手打即時切換）、詞塊組句、點擊句段除錯、聽句辨意（本機日語 TTS 支援 `1.0x`／`0.75x` 語速切換）。
- **三款和風工藝色盤與清晰振假名**：採用 Material 3 設計系統，提供**青磁和紙**、**京都藍染**、**朱紙暖墨**三套淺色／深色主題，基線對齊振假名（全程顯示／點漢字才看／關閉）與語幹詞尾雙色高亮。
- **100% 離線本機儲存**：無帳號、無廣告、無雲端追蹤；支援單檔 JSON 進度匯出與 SHA-256 校驗還原。

## 畫面預覽

以下皆為實機（Pixel 7）畫面截圖：

<p align="center">
  <a href="screenshots/01-today.png"><img src="screenshots/01-today.png" width="220" alt="今日首頁：預習學習卡、暖身小練與快速切換課別"></a>
  <a href="screenshots/02-learn.png"><img src="screenshots/02-learn.png" width="220" alt="預習學習卡：語感解析、振假名例句與避坑提醒"></a>
  <a href="screenshots/03-drill.png"><img src="screenshots/03-drill.png" width="220" alt="主動輸出練習：基線對齊振假名與即時回饋"></a>
  <a href="screenshots/04-course.png"><img src="screenshots/04-course.png" width="220" alt="課程路線：J1–J4 29 單元與全文搜尋"></a>
</p>

## 開發與驗證

需要 Flutter `>=3.50.0`（Dart `>=3.14.0`）：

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
