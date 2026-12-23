# Changelog

All notable changes to Anitty (the unofficial Win32 Ghostty fork) are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Versions follow [Semantic Versioning](https://semver.org/) (`vX.Y.Z`, starting at `v1.4.1`; earlier builds used `windows-v1.4.1-windows.*`).

## [Unreleased]

### Changed

- `anitty --version` now identifies itself as Anitty and displays the upstream Ghostty base version.
- Release builds now use independent Anitty semantic versioning (`vX.Y.Z`) for tagged stable releases alongside a rolling `nightly` pre-release updated on `windows` pushes.

## [1.4.1] - 2026-12-22

Release: [`v1.4.1`](https://github.com/RecursiveFunctions/anitty/releases/tag/v1.4.1).

### Changed

- Release tags and version strings now use standard semantic versioning (`vX.Y.Z`), auto-bumping the patch version on pushes to `windows` with manual `vX.Y.Z` tags or workflow dispatch for minor and major releases.
- Updated bundled iTerm2 color schemes from upstream Ghostty.

### Fixed

- Freed anonymous, orphaned, and scrolled-off Kitty graphics images, enforced image storage limits before decoding, clipped scaled images to their displayed size, and prevented visible images from unloading prematurely.
- Improved terminal emulation for 80/132-column mode switches, alt-screen protected cell clearing, primary cursor saving on alt-screen entry, and scrollback page growth.
- Prevented inherited environment token leaks into child shells and surfaced errors from CLI compatibility flags.
- Fixed internal message queue wakeups and memory cleanup when closing terminal surfaces.

## [1.4.1-windows.19238.g1ef18ec] - 2026-12-12

Release: [`windows-v1.4.1-windows.19238.g1ef18ec`](https://github.com/RecursiveFunctions/anitty/releases/tag/windows-v1.4.1-windows.19238.g1ef18ec).

### Added

- Vertical tabs on Windows (`windows-tabs-location = left` or `right` and `windows-vertical-tabs-width`) with wheel scrolling and active-tab auto-scroll.
- Command Palette (`Ctrl+Shift+P`) toggles for tab layout, theme, opacity/blur, scrollbar, cursor style/blink, focus-follows-mouse, split click-through, split dimming, copy-on-select, mouse hiding, step resize, quick terminal, prompt jumps, and scrollback export.
- `last_active_tab` action to toggle between the two most recent tabs.
- Right-click Copy URL menu item for detected URLs and hyperlinks.
- `split-focus-click-through` option (defaults to focusing splits without clicking through).
- `anitty +toggle-quick-terminal` CLI command (`--class` and `--help`).
- Updated bundled iTerm2 color schemes to the Nov 23 release.

### Changed

- Closing a tab or split only prompts when shell integration detects a running command.
- `+list-keybinds` and formatted config output include `performable:` and `unconsumed:` prefixes.
- Windows release CI auto-publishes on `windows` pushes and `windows-v*` tags.

### Fixed

- Faster Win32 startup and UI painting (earlier font prewarming, reusable paint resources, fewer resize repaints, no release-build frame timing stats).
- Bundled Mesa3D fallback in `bin\mesa\` so GPU-less VMs and RDP sessions start without affecting hardware GPUs, plus startup error dialogs.
- Multi-page reflow crashes, scroll-region wrapping, and prompt marks inside apps like vim.
- Skin-tone emoji 2-cell width and color emoji font selection.
- Trailing punctuation stripping on hovered file paths and safe URL checks in HTML export.
- Extra keypress redraws, idle link hashing, `--help` on `+new-window`/`+new-tab`, `+ssh` tunnel terminfo setup, broken font fallback, and MSVC linking.

## [1.4.1-windows.18895.gfb7a033] - 2026-11-17

Release: [`windows-v1.4.1-windows.18895.gfb7a033`](https://github.com/RecursiveFunctions/anitty/releases/tag/windows-v1.4.1-windows.18895.gfb7a033).

### Fixed

- Cleared mouse capture and button state before opening the Win32 context menu so dismissing it no longer leaves the right button stuck in mouse-reporting apps.
- Made Command Palette and Tab Overview mutually exclusive and kept overlays synced or hidden when tabs or surfaces close.
- Included the tab bar in initial `window-width` / `window-height` sizing even when only one dimension is set.
- Fixed OpenGL frame export vertical orientation and premultiplied sRGB color emoji blending.
- Fell back to the primary font face instead of blanking a row if a deferred fallback face fails to load.
- Sped up scrollback search pruning on large match sets.
- Preserved wrap and semantic prompt state in terminal snapshots when left/right margins are active.

### Changed

- Unified Win32 overlay and tab bar theming around window and surface palettes, including dynamic foreground/background updates.
- Standardized initial window placement, resize, and reset sizing paths.

## [1.4.1-windows] - prior tagged builds

See GitHub [Releases](https://github.com/RecursiveFunctions/anitty/releases) for installer and portable artifacts tagged `windows-v1.4.1-windows.*`. Detailed notes for earlier builds live on those release pages.
