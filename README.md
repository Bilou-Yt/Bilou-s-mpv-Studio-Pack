\# 🎬 Bilou's mpv Studio Pack



A fast, creator-focused Lua script suite for \*\*mpv\*\* on Windows. Built to review, trim, mix multi-track audio, rename, and organize gameplay recordings and raw video clips without ever opening a heavy video editor.



\*Created by \*\*Bilou\*\*\*



\---



\## ✨ Features



\* \*\*Top Creator Toolbar (`creatortoolbar.lua`)\*\*: Sleek floating OSD bar synced seamlessly with ModernZ (`T` to pin/hide manually).

\* \*\*Lossless Clip Trimming (`trimclips.lua`)\*\*: Set In (`I`) and Out (`O`) markers, loop-preview (`P`), and export (`Ctrl+S`) either as a \*\*new file\*\* (preserving all audio tracks and keeping markers active) or \*\*replace the original\*\* in place.

\* \*\*Multi-Track Audio Mixer (`audiomixer.lua`)\*\*: Adjust individual audio track volumes (e.g., Game vs. Mic vs. Discord) directly inside mpv (`A`).

\* \*\*Quick Rename (`rename.lua`)\*\*: Rename the currently playing video file on the fly (`F2`).

\* \*\*Cross-Drive Clip Organizer (`sortclips.lua`)\*\*: Pick a destination folder once (`M` / `Ctrl+M`) and send clips across any drive (`C:` -> `D:`) with one-key Undo (`Ctrl+Z`).

\* \*\*Safe Recycle Bin Delete (`deletecurrent.lua`)\*\*: Confirmation popup (`Ctrl+Del`) that sends unwanted takes straight to the Windows Recycle Bin.

\* \*\*Window State Memory (`windowmemory.lua`)\*\*: Remembers your mpv window size and position between sessions.



\---



\## 🚀 One-Click Installation (Windows)



1\. Make sure \*\*\[mpv](https://mpv.io)\*\* is installed on your PC.

2\. Download the latest \*\*`Bilou-mpv-Studio-Pack.zip`\*\* from the \[Releases](../../releases) page and \*\*extract the folder\*\*.

3\. Double-click \*\*`INSTALL.bat`\*\*.

&#x20;  \* The installer automatically copies Bilou's scripts, custom configs, and fonts into your mpv config folder.

&#x20;  \* It also automatically downloads all required dependencies (\*\*ModernZ\*\*, \*\*thumbfast\*\*, \*\*autoload\*\*, and \*\*FFmpeg\*\*).



\---



\## ⌨️ Keyboard Shortcuts



| Shortcut | Action |

| :--- | :--- |

| \*\*`T`\*\* | Toggle / pin the top Creator Toolbar |

| \*\*`A`\*\* | Open Multi-Track Audio Mixer |

| \*\*`F2`\*\* | Rename current video file |

| \*\*`M`\*\* | Set destination folder (first press) / Move clip to folder |

| \*\*`Ctrl + M`\*\* | Change destination folder |

| \*\*`Ctrl + Z`\*\* | Undo last move \& reopen clip |

| \*\*`I`\*\* / \*\*`O`\*\* | Set Trim \*\*In\*\* (Start) / \*\*Out\*\* (End) point |

| \*\*`P`\*\* | Preview trimmed loop |

| \*\*`Ctrl + S`\*\* | Open Trim Export modal (`1` Save as New • `2` Replace Original) |

| \*\*`Ctrl + Del`\*\* | Move clip to Recycle Bin (with confirmation popup) |



\---



\## 📦 Third-Party Dependencies \& Credits



This pack integrates with and auto-downloads the following open-source projects:

\* \[ModernZ](https://github.com) — Modern OSC interface for mpv

\* \[thumbfast](https://github.com) — High-performance seekbar thumbnail previews

\* \[autoload.lua](https://github.com) — Automatic folder playlist loading

\* \[FFmpeg](https://ffmpeg.org) (\[BtbN Builds](https://github.com)) — Lossless stream-copy video trimming



