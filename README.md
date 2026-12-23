# 🎬 Bilou's mpv Studio Pack

A fast, creator-focused Lua script suite for **mpv** on Windows. Built to review, trim, mix multi-track audio, rename, and organize gameplay recordings and raw video clips without ever opening a heavy video editor.

*Created by **Bilou***

<img width="1919" height="1199" alt="Capture d’écran 2026-12-23 144147" src="https://github.com/user-attachments/assets/1f8ae1c4-9622-44a4-9a04-311bef3a9abd" />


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

## 📸 Preview

| Top Creator Toolbar & ModernZ OSC | Multi-Track Audio Mixer (`A`) |
| :---: | :---: |
| <img width="1919" height="1199" alt="Capture d’écran 2026-12-23 143805" src="https://github.com/user-attachments/assets/80d21a6b-938f-40ff-b21e-46b1a85340a4" /> | <img width="1919" height="1199" alt="Capture d’écran 2026-12-23 143847" src="https://github.com/user-attachments/assets/476fbcdc-f9db-49f2-b39c-8c150ea5efa6" /> |

| Quick File Rename (`F2`) | Safe Move & Recycle Bin Delete (`Ctrl+Del`) |
| :---: | :---: |
| <img width="1919" height="1199" alt="Capture d’écran 2026-12-23 143929" src="https://github.com/user-attachments/assets/0220300d-4589-494c-9415-63f0b7b21537" /> | <img width="1919" height="1199" alt="Capture d’écran 2026-12-23 144028" src="https://github.com/user-attachments/assets/783af39f-9e2b-4980-b029-6e646b878764" /> |


---

## 🚀 How to Install

### Option A: One-Click Automatic Install (Recommended)
1. Download **`Bilou's-mpv-Studio-Pack-v1.0.0.zip`** from the **[Releases](../../releases/latest)** page.
2. **Extract** the `.zip` folder anywhere on your PC.
3. Double-click **`INSTALL.bat`** and follow the on-screen prompts (automatically installs `mpv` if missing, sets up configs/fonts, and downloads ModernZ, thumbfast, autoload, and FFmpeg).

### Option B: Manual Install
1. Download **`Bilou's-mpv-Studio-Pack-v1.0.0.zip`** from the **[Releases](../../releases/latest)** page and **extract** it.
2. Copy **`scripts/`**, **`script-opts/`**, and **`mpv.conf`** into your mpv config folder (`%APPDATA%\mpv\` or your `portable_config\` folder next to `mpv.exe`).
3. Make sure the required dependencies are installed in your mpv setup:
   * **ModernZ** (`modernz.lua` + `modernz-icons.ttf`), **thumbfast** (`thumbfast.lua`), and **autoload** (`autoload.lua`) in `scripts/` (and `fonts/`).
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
* [ModernZ](https://github.com/Samillion/ModernZ/tree/main) — Modern OSC interface for mpv
* [thumbfast](https://github.com/po5/thumbfast) — High-performance seekbar thumbnail previews
* [FFmpeg](https://ffmpeg.org) ([gyan.dev](https://www.gyan.dev/ffmpeg/builds/)) — Lossless stream-copy video trimming

---

## 🤖 Development Note

Designed, tested, and made by **Bilou**
Lua and PowerShell scripting made with AI assistance.
