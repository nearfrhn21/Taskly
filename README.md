# NotchTask

A lightweight, 100% local-first native macOS productivity utility anchored to the MacBook display notch (with full multi-display & non-notch monitor support).

## Features
- **Tasks** (`⌘1`): Pinned top inline input, oldest-to-newest ordering, completed tasks sink to bottom, inline feedback & overflow scrollbar bounce.
- **Notes** (`⌘2`): Auto-focused scratchpad with real-time local auto-save, `⌘A` Select All, and one-click Copy button.
- **Board / Moodboard** (`⌘3`): Drag-and-drop images from any app to automatically open the Board, paste images / `#HEX` color swatches / website links (`⌘V`) with automatic website thumbnails, and confirmed Clear action.
- **Timer** (`⌘4`): Preset duration pills (`20m`–`4 hr`), click-to-edit readout, background countdown, minimized notch indicator with 3-minute completion hold, and native notifications.
- **Calendar** (`⌘5`): Local macOS `EventKit` sync, 6-month scrollable date strip with `<` / `>` week navigation, week badges (`Week 1`, `Week 2`, ...), and `◎` jump-to-today button.
- **Settings** (`⌘,`): Standalone floating modal for **Dark**, **Light**, and **Liquid Glass** themes, sound toggles, copy/paste permission, and Launch at Login.

## Privacy & Storage
- **100% Local-First**: Zero accounts, zero telemetry, zero external backend servers. Works offline.
- Data is stored locally in `~/Library/Application Support/NotchTask/` with owner-only (`0700`/`0600`) permissions.

## Build & Run (No Xcode Required)
Requires macOS 13.0+ and Apple Command Line Tools (`swift`).

```bash
./build_app.sh
open NotchTask.app
```

Toggle anytime by hovering the notch/top-center of any display or pressing **`⌥ + Space`**.
