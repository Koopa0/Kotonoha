# Screenshots

README files use these four app-only framed captures (`1080 × 2212`, system status bar and gesture pill removed, rounded corners with subtle border for Light/Dark GitHub contrast) from Android (Pixel 7) running the N5–N4 (J1–J4) Kotonoha app.

| File | Screen |
| --- | --- |
| `01-today.png` | 今日 — study-first home, daily goal ring, learn & warm-up CTAs, upcoming carousel |
| `02-learn.png` | 預習學習卡 — grammar nuance, furigana examples with audio, Taiwan-learner tips |
| `03-drill.png` | 主動練習 — baseline-aligned furigana, active output drill, instant feedback |
| `04-course.png` | 課程路線 — J1–J4 29 units with Material 3 SearchAnchor |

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
