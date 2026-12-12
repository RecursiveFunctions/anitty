# Changelog

All notable changes to Anitty (the unofficial Win32 Ghostty fork) are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Versions follow the Windows packaging string (`1.4.1-windows` and tagged builds such as `windows-v1.4.1-windows.*`).

## [Unreleased]

## [1.4.1-windows.19238.g1ef18ec] — 2026-12-12

Release: [`windows-v1.4.1-windows.19238.g1ef18ec`](https://github.com/RecursiveFunctions/anitty/releases/tag/windows-v1.4.1-windows.19238.g1ef18ec).

### Added

- **Vertical tabs on Windows**: Set `windows-tabs-location = left` or `right` for a native tab sidebar. `windows-vertical-tabs-width` controls its width; long lists scroll with the mouse wheel and keep the active tab visible.
- **Expanded Command Palette options**: Switch vertical tabs (`Toggle Vertical Tabs`, `Vertical Sidebar (Left/Right)`, `Horizontal Bar (Top)`, wider/narrower sidebar, tab bar visibility) and toggle live runtime options (Ghostty terminal-colored window theme, background opacity/blur, scrollbar, cursor style/blink, focus-follows-mouse, split click-through, unfocused split dimming, copy-on-select, mouse hide-while-typing, window step resize, quick terminal, prompt navigation, and scrollback export) directly from `Ctrl+Shift+P`.
- **Last active tab**: The `last_active_tab` action switches to the previously active tab and toggles between the two most recent tabs when repeated.
- **Copy URL context action**: Right-click a detected URL or OSC 8 hyperlink and choose Copy URL without holding a link modifier.
- **Split focus click-through (`split-focus-click-through`)**: Clicking an inactive split pane focuses it without sending that first click into the terminal by default; set to `true` to focus and click/select in one gesture.
- **Quick terminal CLI on Windows**: `anitty +toggle-quick-terminal` (with `--class` and `--help`) now toggles the quick terminal in a running Windows instance.
- **Updated color schemes**: Synced bundled iTerm2 themes to the Nov 23 release.

### Changed

- **Smarter close confirmation**: Closing a tab or split only prompts when shell integration has detected prompts and a command is running, so plain `cmd.exe` or shells without OSC 133 close cleanly by default.
- **Keybind listing**: `+list-keybinds` and formatted config output now include prefixes like `performable:` and `unconsumed:`.
- **Windows release CI**: Code pushes to `windows` and `windows-v*` tags auto-publish releases, skip already-published commits, and embed the latest changelog section.

### Fixed

- **Win32 startup, UI paint, and frame-pacing performance**: Moved Windows font index prewarming to the beginning of startup so font indexing overlaps with window/OpenGL initialization; eliminated per-paint GDI brush/pen/bitmap and UTF-16 heap allocation churn across `TabBar`, `CommandPalette`, `TabOverview`, and `SearchOverlay` via stock `DC_BRUSH`/`DC_PEN`, `BrushCache`, and reusable backbuffers; skipped redundant tab bar `MoveWindow` repaints when tab bar geometry is unchanged during resize; and compiled out per-frame `QueryPerformanceCounter` stats in release builds.
- **GPU-less VM / RDP first-run startup**: Release installers and portable zips now bundle Mesa3D (`opengl32.dll`, `libgallium_wgl.dll`, `dxil.dll`) in `bin\mesa\`, and Anitty automatically falls back to it when the system OpenGL driver lacks OpenGL 4.3 Core (such as Hyper-V, Azure Virtual Desktop, and RDP sessions) without affecting hardware GPUs. Fatal Win32 startup errors now display an error dialog instead of exiting silently.
- **Terminal reflow**: Fixed resize crashes and dropped formatting when wrapped lines with emoji or hyperlinks span multiple scrollback pages.
- **Scroll regions & prompts**: Scrolling inside apps like vim keeps wrapped URLs and wide characters intact, and preserves prompt jump marks under left/right margins.
- **Skin-tone emoji**: Emoji bases with skin-tone modifiers now take 2 cells and pick color emoji fonts properly.
- **Paths & HTML export**: File path hover strips trailing sentence punctuation (`.`, `?`, `!`, `;`), and HTML copy/export blocks unsafe link schemes like `javascript:` while percent-encoding non-ASCII URLs.
- **Rendering & stability**: Typing no longer draws an extra stale frame before the shell echoes, idle frames skip per-cell link hashing, `+new-window`/`+new-tab` honor `--help`, `+ssh` skips terminfo setup on tunnels and non-interactive commands, broken font charmaps fall back cleanly, and MSVC `libghostty-vt` builds link cleanly.

## [1.4.1-windows.18895.gfb7a033] — 2026-11-17

Release: [`windows-v1.4.1-windows.18895.gfb7a033`](https://github.com/RecursiveFunctions/anitty/releases/tag/windows-v1.4.1-windows.18895.gfb7a033).

### Fixed

- **Win32 context menu / mouse reports**: Clear mouse capture, `mouse_buttons`, and `click_state` before `TrackPopupMenuEx` so dismissing a Shift+right-click (or Menu key) context menu no longer leaves the right button stuck “held” in SGR mouse reports (upstream #15260 / #11342).
- **Win32 overlays**: Command Palette and Tab Overview are mutually exclusive; overlays hide or refresh when tabs/surfaces change so closed surfaces are never kept as stale `.jump` pointers.
- **Win32 window sizing**: `window-width` / `window-height` honor the tab bar on initial launch (`window-show-tab-bar = always`) and when only one dimension is configured (upstream #14157).
- **OpenGL export orientation**: Frame export blits top-row-first (`blitToExport`); redundant GTK snapshot Y-flip removed (upstream #15207).
- **Color emoji / color glyphs**: Decode premultiplied sRGB color glyphs correctly under linear blending (OpenGL + Metal shaders; upstream #14967).
- **HarfBuzz fallback faces**: If a deferred fallback face fails to load, fall back to the primary regular face instead of blanking the whole row (upstream #15216).
- **Scrollback search**: Memoize page-node validity in `pruneHistory` so pruning large match sets is not `O(matches × pages)` (upstream #15272).
- **libghostty-vt / DECSLRM snapshots**: Preserve `pending_wrap` at a scrolling-region right margin and keep `semantic_prompt` across partial-row clones when left/right margins are active (upstream #15265 / #15266).

### Changed

- Shared `Window.palette` / `Surface.palette` drive Tab Bar, Command Palette, Tab Overview, Search Overlay, and Surface Overlay colors (including OSC 10/11 dynamic fg/bg).
- Overlay sync on tab move/transfer, split focus, relayout, and color changes; `setInitialSize` / `place` / `resetWindowSize` go through `configuredOuterSize`.
- Snapshot `pending_wrap` checks simplified; kaitai verifier allows DECSLRM right margins.

Commits: `8f6f91bac`, `3a7ab0383` (on top of `3fb0cc4dd`).

## [1.4.1-windows] — prior tagged builds

See GitHub [Releases](https://github.com/RecursiveFunctions/anitty/releases) for installer/portable artifacts tagged `windows-v1.4.1-windows.*`. Detailed notes for earlier tip commits live in those release pages until backfilled here.
