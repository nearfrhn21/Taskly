# Taskly Custom Icons

Drop your custom icons into the folders below. Taskly loads them automatically and falls back to SF Symbols for any slot left empty.

## Recommended Formats
- **UI Icons (Navigation, Indicators, Controls, Settings)**:
  - **`.pdf`** *(best — native macOS vector, infinitely sharp on all Retina displays)*
  - **`.svg`** *(supported — automatically rendered sharp at build time)*
  - **`.png`** *(export at `@2x` or `@3x`, e.g. `48×48 px` or `64×64 px`)*
  - Export UI icons as **monochrome (solid black or white with transparent background)** so Taskly can tint them automatically for Dark, Light, Liquid Glass, and Orange accents.
- **App Icon (`AppIcon/`)**:
  - **`AppIcon.png`** at **`1024×1024 px`** (full color, macOS rounded-square style). `build_app.sh` automatically compiles it into `AppIcon.icns`.

---

## Folder Map & Filenames

| Folder | Filename (`.pdf`, `.svg`, or `.png`) | Used For |
| :--- | :--- | :--- |
| `AppIcon/` | `AppIcon.png` | macOS `.app` bundle icon (`1024×1024`) |
| `Navigation/` | `task`, `notes`, `board`, `timer`, `calendar`, `settings` | Bottom navigation pill & Settings circle |
| `Indicators/` | `menubar`, `wing-task`, `wing-timer` | Menu bar icon & minimized notch indicators |
| `Controls/` | `play`, `pause`, `reset`, `copy`, `clear`, `today`, `chevron-left`, `chevron-right`, `check`, `close` | Buttons & in-app actions |
| `Settings/` | `theme`, `sound-task`, `sound-notes`, `sound-timer`, `copy-paste`, `startup` | Settings modal row icons |
