# 04 - Current state of the Win32 port (Anitty)

This summarizes what the `win32` runtime (`src/apprt/win32/`) implements today and what remains unsupported. Task files in `windows/docs/tasks/` and `windows/docs/STATUS.md` are archival P0-P5 bring-up records from September 2026.

User-facing documentation: `dist/windows/README-windows.md`, `README.md`, `CHANGELOG.md`, `HACKING.md`, and `src/shell-integration/README.md`.

## Build and packaging

| Item | State | Ref |
| --- | --- | --- |
| `win32` runtime (`anitty.exe`, default for Windows targets; MSVC ABI default, GNU ABI works) | done | `src/apprt/runtime.zig`, `src/build/GhosttyExe.zig` |
| GUI-subsystem exe, `mainCRTStartup` entry; console attached for Debug builds and `+actions` | done | `src/build/GhosttyExe.zig`, `src/os/windows.zig` |
| Manifest (PerMonitorV2, comctl32 v6, longPathAware, UTF-8 ACP) and VERSIONINFO | done | `dist/windows/anitty.manifest`, `dist/windows/anitty.rc` |
| Windows CI (`build-windows-app`) + release CI (`release-windows.yml`, baseline + AVX2) | done | `.github/workflows/test.yml`, `.github/workflows/release-windows.yml` |
| Release zip (`make-zip.ps1`), Inno Setup per-user installer, Jump List, and "Open Anitty here" | done | `dist/windows/make-zip.ps1`, `dist/windows/installer/anitty.iss`, `src/apprt/win32/jumplist.zig` |
| Bundled ConPTY (`conpty.dll` + `OpenConsole.exe`) and Mesa3D VM/RDP OpenGL fallback (`bin\mesa\`) | done | `dist/windows/make-zip.ps1`, `src/renderer/opengl/wgl.zig` |
| SignPath Authenticode signing (`sign-release.ps1`) and in-app updater (`check_for_updates`) | done (`updater.zig` verifies `SHA256SUMS.txt`; SignPath runs in CI when configured) | `dist/windows/sign-release.ps1`, `src/apprt/win32/updater.zig` |
| winget manifest, ARM64 builds | not done | `dist/windows/README-windows.md` |
| Compiled terminfo | source only locally (`TERM=xterm-256color`); `+ssh` installs `xterm-ghostty` remotely | `src/build/GhosttyResources.zig`, `src/cli/ssh.zig` |
| i18n | off on Windows (build default) | `src/build/Config.zig` |

## Application runtime (`src/apprt/win32/`)

| Item | State | Ref |
| --- | --- | --- |
| Message loop, wakeup, message-only window, quit timer, session state save/restore | done | `App.zig`, `SessionState.zig` |
| Multiple windows, `goto_window`, quit/close-all confirmation, smart close confirmation | done | `Window.zig`, `App.zig`, `dialogs.zig` |
| Tabs (horizontal top bar + left/right vertical sidebar, drag reorder, wheel scroll, MRU `last_active_tab`, tear-off) | done | `TabBar.zig`, `TabMru.zig`, `Window.zig` |
| Splits (`SplitTree(*Surface)`, divider drag resize, zoom, equalize, `split-focus-click-through`, unfocused split dimming) | done | `SplitView.zig`, `SurfaceOverlay.zig`, `Window.zig` |
| Overlays & UI: Command Palette, Tab Overview, Search Overlay, Terminal Inspector, Quick Terminal, Global Hotkeys, Undo/Redo | done | `CommandPalette.zig`, `TabOverview.zig`, `SearchOverlay.zig`, `InspectorWindow.zig`, `QuickTerminal.zig`, `hotkeys.zig`, `UndoHistory.zig` |
| DPI (PerMonitorV2, `WM_DPICHANGED` reflow), live resize, minimize pauses rendering | done | `Window.zig`, `Surface.zig` |
| Keyboard: layouts, AltGr, dead keys, kitty protocol, `VK_PACKET`/surrogates, `f11` fullscreen | done | `key.zig`, `Surface.zig`, `src/config/Config.zig` |
| `win32-input-mode` (`CSI ? 9001 h`) in Win32 apprt | not wired (VT key sequences sent instead; `libghostty-vt` supports encoding) | `src/apprt/win32/` |
| IME: preedit, commit through key path, candidate window at cursor | code + unit tests done; live JA/ZH/KO IME verification still flagged in README | `ime.zig` |
| Mouse: SGR reports, double-click time, precision wheel, capture loss, drag autoscroll, cursor shapes, hide while typing | done | `Surface.zig` |
| Clipboard: `CF_UNICODETEXT` + `CF_HTML`, unsafe-paste/OSC 52 write prompts, `copy-on-select=primary|clipboard` | done (OSC 52 read unreachable due to ConPTY) | `clipboard.zig`, `cf_html.zig` |
| Chrome & visual effects: dark/light/ghostty title bar, DWM backdrop/transparency (`toggle_background_opacity`), bell (audio, attention, title, `DWMWA_BORDER_COLOR` border), fullscreen, maximize, secure input (`SetWindowDisplayAffinity`) | done | `Window.zig`, `BellAudio.zig` |
| Dialogs & URL safety: TaskDialog confirmations, config error dialogs, `prompt_title`, `open_config`, untrusted URL prompt, `export_terminal_io` | done | `dialogs.zig`, `UntrustedUrl.zig` |
| IPC: `+new-window`/`+new-tab`/`+toggle-quick-terminal` via `WM_COPYDATA` | done (elevated <-> non-elevated blocked by UIPI) | `ipc.zig` |
| Taskbar progress (OSC 9;4), WinRT toast notifications, tray balloon fallback, `command_finished`, `float_window`, `toggle_visibility` | done | `taskbar.zig`, `toast.zig` |
| `show_gtk_inspector` | not applicable (GTK-only) | `App.zig` |

## Terminal I/O, renderer, fonts, and OS layer

| Item | State | Ref |
| --- | --- | --- |
| ConPTY open/resize/close, Job object (`BREAKAWAY_OK`), foreground PID, OSC 7 Windows paths, PowerShell/cmd shell integration | done | `src/pty.zig`, `src/Command.zig`, `src/shell-integration/powershell/` |
| OpenGL 4.3 core via WGL, optional DXGI/WARP presenter (`GHOSTTY_WIN32_PRESENTER`), bundled Mesa3D fallback (`ANITTY_OPENGL_DRIVER`) | done | `src/renderer/opengl/wgl.zig`, `d3d11_presenter.zig` |
| Font discovery (system + per-user, TTC, variable instances, per-script fallback), Noto Color Emoji | done (`Segoe UI Emoji` COLR renders grayscale; `.fon` bitmap fonts skipped) | `src/font/discovery.zig`, `src/font/face/freetype.zig` |
| Config `%APPDATA%\ghostty\config.ghostty` (`%LOCALAPPDATA%` fallback), crash minidumps in `%LOCALAPPDATA%\ghostty\crash`, `+crash-report`, `+ssh` (without ControlMaster) | done | `src/os/xdg.zig`, `src/crash/minidump.zig`, `src/cli/` |
