# Screenshots

All seven README screenshots are captured in a single unified **Celadon Washi Light (青磁和紙)** palette with matching rounded framing and a subtle warm hairline border so both **Mobile** (`491 × 1024`) and **Desktop & Web Studio** (`1024 × 640`) showcase one consistent visual identity across Light and Dark GitHub themes.

## Mobile (Android / iOS)

| File | Screen |
| --- | --- |
| `01-today.png` | 今日 — 4-pillar mobile home, live Japanese example, study & warm-up CTAs |
| `02-learn.png` | 預習學習卡 — example-first grammar card, furigana audio, Taiwan-learner tips |
| `03-drill.png` | 主動練習 — two-zone thumb dock, baseline-aligned furigana, Quiet/Audio toggle |
| `04-course.png` | 課程路線 — J1–J4 29 units with read-only status badges and offline reverse search |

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
