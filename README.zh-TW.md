<h1><img src="assets/icon/app_icon.png" width="36" height="36" alt=""> 言の葉 · Kotonoha</h1>

[English](README.md) | 繁體中文 | [日本語](README.JP.md)

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat&logo=flutter&logoColor=white)](https://flutter.dev)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue?style=flat)](LICENSE)

離線優先的繁體中文日語主動學習 App，對齊《大家的日本語》與 JLPT N5–N4 核心課綱，收錄 **J1–J4 共 29 個單元**、**127 個文法重點**、**367 道實戰題組**與 **149 個分級動詞／形容詞活用詞庫**。

## 學習流程與核心設計

- **先預習、再小練、隨時複習**：
  - **例句優先的預習學習卡（自動記憶頁碼）**：先聽看生活例句與避坑提醒，需要時再展開詳細語感解說；活用課別內嵌**互動活用實驗台與音變對照矩陣**（支援遮答回想），並自動記住上次閱讀進度。
  - **3 題微練習（約 1 分鐘）& 5 題暖身**：忙碌時點一下就能完成 3 題不追加補題的微練習；首頁也提供 6 題跨課輕鬆複習、常錯陷阱診斷專練，以及自選形態的**動詞活用衝刺**（不會污染已學課別進度）。
- **J1–J4 29 課全開放（不硬鎖進度）**：
  - **J1（N5 L01–L05）**：名詞句、こ・そ・あ 距離系統、時間與ます形、移動助詞。
  - **J2（N5 L06–L10）**：他動詞を、動作場所で、授受與道具、い/な形容詞、好惡能力與存在句。
  - **J3（N5 L11–L20）**：數量詞、比較、欲求、て形・ない形・辭書形・た形與普通形。
  - **J4（N5 L21–L25＋N4 核心）**：引用、連體修飾、授受、條件比較、可能／意向／受身／使役、補助動詞與敬語。
  - 內建 **6 大跨課混淆專練**（`は・が・も・の`、`に・で・へ・と`、四條件 `と・ば・たら・なら`、受身使役自他動詞等），以及支援**離線變形反查**的全文搜尋：直接輸入 `食べなかった`、`待たされました` 或羅馬拼音即可反查原形並開啟活用表。
- **六大主動輸出題型與捷運安靜模式**：助詞辨析、**語境雙洞題（助詞＋動詞形態連動）**、動詞／形容詞即時活用（支援單手點選、日文鍵盤與羅馬拼音即時預覽）、詞塊組句（接受人工審核的自然日文等價語序）、點擊句段除錯，以及支援**先開口回答再揭曉**的聽力回應題；可隨時切換**安靜模式**，且無語音可用時絕不扣分。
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
