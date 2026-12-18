# Screenshots

README files showcase both **Mobile** (`1080 × 2212` app-only framed captures from Android Pixel 7 in Warm Washi Light) and **Desktop & Web Studio** (`1280 × 800` captures from Flutter Web Wasm / macOS layout in Warm Sumi Dark).

## Mobile (Android / iOS)

| File | Screen |
| --- | --- |
| `01-today.png` | 今日 — study-first home, learn & warm-up CTAs |
| `02-learn.png` | 預習學習卡 — example-first grammar card, furigana audio, Taiwan-learner tips |
| `03-drill.png` | 主動練習 — two-zone thumb dock, baseline-aligned furigana, instant feedback |
| `04-course.png` | 課程路線 — J1–J4 29 units with offline reverse search |

## Desktop & Web Studio (macOS / Web Wasm)

| File | Screen |
| --- | --- |
| `05-desktop-today.png` | Today Studio — 4-pillar sidebar, `⌘K` search, single-focus lesson card with live Japanese sentence |
| `06-desktop-course.png` | Course Master-Detail (`/#/course/L14`) — J1–J4 list synced live with grammar skeleton inspector |
| `07-desktop-practice.png` | Practice Hub — output modes, 6 cross-unit contrast packs, and offline P2 visual labs |

## Recapturing Clean Screenshots

When capturing fresh screenshots on an Android device or emulator, enable System UI Demo Mode first (or crop out the status bar and gesture bar after capture):

```bash
adb shell settings put global sysui_demo_allowed 1
adb shell am broadcast -a com.android.systemui.demo -e command clock -e hhmm 1200
adb shell am broadcast -a com.android.systemui.demo -e command notifications -e visible false
adb shell am broadcast -a com.android.systemui.demo -e command battery -e level 100 -e plugged false
# Restore after capture:
adb shell am broadcast -a com.android.systemui.demo -e command exit
```
