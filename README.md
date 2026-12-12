<div align="center">

<br/>

<img src="Icons/AppIcon/AppIcon.png" alt="Taskly App Icon" width="112" height="112" />

# Taskly

A lightweight, local-only macOS utility for quick tasks, notes with inline math, a drag-and-drop reference board, a focus timer, and your local Apple Calendar.

<p>
  <a href="https://github.com/nearfrhn21/Taskly/releases/latest/download/Taskly-1.1.0.dmg"><strong>Download Taskly-1.1.0.dmg</strong></a> &nbsp;·&nbsp;
  <a href="#features">Features</a> &nbsp;·&nbsp;
  <a href="#placement-modes">Placement Modes</a> &nbsp;·&nbsp;
  <a href="#themes--sounds">Themes</a> &nbsp;·&nbsp;
  <a href="#keyboard-shortcuts">Shortcuts</a> &nbsp;·&nbsp;
  <a href="#installation">Install</a>
</p>

<br/>

<img src="docs/assets/hero.svg" alt="Taskly preview" width="100%" />

</div>

---

## Features

<p align="center">
  <img src="docs/assets/spaces-bento.svg" alt="Taskly tabs overview: Tasks, Notes, Board, Timer, and Calendar" width="100%" />
</p>

### 1. Tasks
- **Quick entry:** Input field is pinned at the top — type a task and press **Enter** to add it.
- **Reorder & edit:** Drag rows by their handle to reorder, or right-click to edit, delete, or clear completed tasks.
- **Auto-sorting:** Checked tasks automatically move to the bottom of the list with strikethrough styling.
- **Status indicator:** Active task count is shown in the macOS menu bar while minimized.

### 2. Notes
- **Multiple notes:** Create, switch between, and delete notes from the top-right notes list popover. All edits auto-save locally.
- **Smart lists:** Type `- ` for bullet lists or `1. ` for auto-incrementing numbered lists.
- **Inline calculator:** Type a math expression followed by `=` on its own line (e.g. `680 * 2=` or `(120 + 45) / 3=`) to display the live result inline. Type `total` on a new line to sum all calculated results above it.
- **Plain-text copy:** Clicking **Copy** copies the note (including computed results) as unformatted plain text.

### 3. Board
- **Drag from anywhere:** Drag an image from Finder, Safari, or Chrome toward the notch — Taskly automatically opens on the Board tab so you can drop it in.
- **Paste with `⌘V`:** Supports four item types:
  - **Images** (stored locally inside Application Support)
  - **`#HEX` colors** (renders a color swatch; click to copy the hex code)
  - **Website links** (fetches a preview thumbnail when available, or falls back to a clean link card)
  - **Text snippets** (saved as compact `.txt` file cards; click anytime to copy as plain text)
- **Clear confirmation:** Two-step Clear button to prevent accidental deletion.

### 4. Timer
- **Presets & custom durations:** Quick presets (`25m`, `40m`, `1hr`, `2hrs`, `4hrs`) or click the time readout to type a custom value (such as `15m`, `1h30m`, `90s`, or `00:45:00`).
- **Background countdown:** Keeps counting accurately while switching tabs or minimized, displays the live countdown in the menu bar, and triggers a native macOS notification and sound on completion.

### 5. Calendar
- **Local Apple Calendar sync:** Reads events directly from macOS `EventKit` — reflects any calendars already set up in Apple Calendar (Local, iCloud, Google, Exchange) without handling accounts or passwords.
- **Navigation:** Scrollable date strip spanning 3 months back and 6 months ahead, previous/next week arrows, a jump-to-today (`◎`) button, event indicator dots, hover tooltips, and click-to-open in Apple Calendar.
- **Disconnect anytime:** Unsync Calendar or clear all local data from Settings.

---

## Placement Modes

Switch between three placement modes anytime via **Settings → Appearance → Location** or the **menu bar icon → Location**:

| Mode | Behavior |
| :--- | :--- |
| **Notch** *(default)* | Anchored to the MacBook notch (or top-center menu bar on external / non-notch displays). Hover or press **`⌥ Space`** to open; move cursor away or press **`Esc`** to minimize. |
| **Dock** | Embeds Taskly as a standard app icon in your macOS Dock. Click the Dock icon to open Taskly anchored right above or beside it; click outside, press **`Esc`**, or click the Dock icon again to close. |
| **Floating** | Detaches Taskly as a draggable, always-on-top card that stays open while you work in other apps and remembers its position across restarts. Minimize with the top-left `−` button, **`Esc`**, or **`⌥ Space`**. |

---

## Themes & Sounds

<p align="center">
  <img src="docs/assets/themes-showcase.svg" alt="Taskly themes: Dark, Light, and Spider-Verse" width="100%" />
</p>

Taskly includes three built-in themes, each with optional synthesized sound effects (configurable individually in Settings for task completion, note copying, and timer completion):

| Theme | Appearance | Sound Profile |
| :--- | :--- | :--- |
| **Dark** | Pure black background with orange accents | Standard macOS chimes |
| **Light** | Light neutral surface with dark text | Marimba & bell tones |
| **Spider-Verse** | Deep ink black, crimson, cyan & halftone background | Synth & glitch tones |

---

## Keyboard Shortcuts

| Action | Shortcut |
| :--- | :--- |
| Toggle Taskly | **`⌥ Space`** |
| Switch tabs (Task / Notes / Board / Timer / Calendar) | **`⌘ 1`** – **`⌘ 5`** |
| Paste image, link, `#hex`, or text into Board | **`⌘ V`** |
| Open Settings | **`⌘ ,`** |
| Close / minimize panel | **`Esc`** |

---

## Storage, Privacy & Specs

- **100% local:** No accounts, no cloud sync, no telemetry, and 0 open network sockets at idle (network is only used on demand if you paste a URL onto the Board to fetch a link thumbnail).
- **Local data path:** Tasks, notes, board items, and preferences are stored in `~/Library/Application Support/Taskly/` with `0700` / `0600` owner-only permissions.
- **Tech stack:** Native Swift 5.9+, SwiftUI, AppKit, and EventKit with zero third-party dependencies.
- **Footprint:** Universal binary (`arm64` + `x86_64`), ~2.6 MB `.app` / `.dmg`, ~27 MB RAM idle, 0% CPU idle.

---

## Installation

Requires **macOS 13 (Ventura)** or later (Apple Silicon or Intel).

### Option 1: Download DMG
1. Download **[Taskly-1.1.0.dmg](https://github.com/nearfrhn21/Taskly/releases/latest/download/Taskly-1.1.0.dmg)** (or grab it from the [Releases page](https://github.com/nearfrhn21/Taskly/releases/latest)).
2. Open the `.dmg` and drag **Taskly** into **Applications**.
3. **First-time launch:** Since this app is ad-hoc signed (not notarized with a paid Apple Developer account), macOS will block it on the first open:
   - Open **Taskly** once from **Applications** and click **Done** / **OK**.
   - Go to **System Settings → Privacy & Security → Security** and click **Open Anyway**.
   - After that, it opens normally (you can also enable **Open app at startup** in Settings).

### Option 2: Build from Source
No Xcode required — only Apple Command Line Tools (`swift`):

```bash
git clone https://github.com/nearfrhn21/Taskly.git
cd Taskly
./build_app.sh
open Taskly.app
```

To build a Universal `.dmg` locally:

```bash
./build_dmg.sh
```

---

## License

Released under the [MIT License](LICENSE). Feel free to use, modify, or share.
