# 🎬 Bilou's mpv Studio Pack

A fast, creator-focused Lua script suite for **mpv** on Windows. Built to review, trim, mix multi-track audio, rename, and organize gameplay recordings and raw video clips without ever opening a heavy video editor.

*Created by **Bilou***

---

## ✨ Features

* **Top Creator Toolbar (`creatortoolbar.lua`)**: Sleek floating OSD bar synced seamlessly with ModernZ (`T` to pin/hide manually).
* **Lossless Clip Trimming (`trimclips.lua`)**: Set In (`I`) and Out (`O`) markers, loop-preview (`P`), and export (`Ctrl+S`) either as a **new file** (preserving all audio tracks and keeping markers active) or **replace the original** in place.
* **Multi-Track Audio Mixer (`audiomixer.lua`)**: Adjust individual audio track volumes (e.g., Game vs. Mic vs. Discord) directly inside mpv (`A`).
* **Quick Rename (`rename.lua`)**: Rename the currently playing video file on the fly (`F2`).
* **Cross-Drive Clip Organizer (`sortclips.lua`)**: Pick a destination folder once (`M` / `Ctrl+M`) and send clips across any drive (`C:` -> `D:`) with one-key Undo (`Ctrl+Z`).
* **Safe Recycle Bin Delete (`deletecurrent.lua`)**: Confirmation popup (`Ctrl+Del`) that sends unwanted takes straight to the Windows Recycle Bin.
* **Window State Memory (`windowmemory.lua`)**: Remembers your mpv window size and position between sessions.

---

## 🚀 How to Install

### Option A: One-Click Automatic Install (Recommended)
1. Download **`Bilou's-mpv-Studio-Pack-v1.0.0.zip`** from the **[Releases](../../releases/latest)** page.
2. **Extract** the `.zip` folder anywhere on your PC.
3. Double-click **`INSTALL.bat`** and follow the on-screen prompts (automatically installs `mpv` via `winget` if missing, sets up configs/fonts, and downloads ModernZ, thumbfast, autoload, and FFmpeg).

### Option B: Manual Install
1. Download **`Bilou's-mpv-Studio-Pack-v1.0.0.zip`** from the **[Releases](../../releases/latest)** page and **extract** it.
2. Copy **`scripts/`**, **`script-opts/`**, and **`mpv.conf`** into your mpv config folder (`%APPDATA%\mpv\` or your `portable_config\` folder next to `mpv.exe`).
3. Make sure the required dependencies are installed in your mpv setup:
   * **ModernZ** (`modernz.lua` + `fluent-system-icons.ttf`), **thumbfast** (`thumbfast.lua`), and **autoload** (`autoload.lua`) in `scripts/` (and `fonts/`).
   * **`ffmpeg.exe`** placed right next to **`mpv.exe`** (required for lossless clip trimming).

---

## ⌨️ Keyboard Shortcuts

| Shortcut | Action |
| :--- | :--- |
| **`T`** | Toggle / pin the top Creator Toolbar |
| **`A`** | Open Multi-Track Audio Mixer |
| **`F2`** | Rename current video file |
| **`M`** | Set destination folder (first press) / Move clip to folder |
| **`Ctrl + M`** | Change destination folder |
| **`Ctrl + Z`** | Undo last move & reopen clip |
| **`I`** / **`O`** | Set Trim **In** (Start) / **Out** (End) point |
| **`P`** | Preview trimmed loop |
| **`Ctrl + S`** | Open Trim Export modal (`1` Save as New • `2` Replace Original) |
| **`Ctrl + Del`** | Move clip to Recycle Bin (with confirmation popup) |

---

## 📦 Third-Party Dependencies & Credits

This pack integrates with and auto-downloads the following open-source projects:
* [ModernZ](https://github.com) — Modern OSC interface for mpv
* [thumbfast](https://github.com) — High-performance seekbar thumbnail previews
* [autoload.lua](https://github.com) — Automatic folder playlist loading
* [FFmpeg](https://ffmpeg.org) ([BtbN Builds](https://github.com)) — Lossless stream-copy video trimming
