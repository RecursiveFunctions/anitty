<h1>
<p align="center">
  Anitty
</h1>
  <p align="center">
    Unofficial native Win32 terminal emulator forked from <a href="https://github.com/ghostty-org/ghostty">Ghostty</a>.
    <br />
    <a href="https://github.com/RecursiveFunctions/anitty/releases"><img src="https://img.shields.io/github/v/release/RecursiveFunctions/anitty?label=release&color=37B836" alt="Latest Release"></a>
    <a href="https://github.com/RecursiveFunctions/anitty/actions/workflows/release-windows.yml"><img src="https://github.com/RecursiveFunctions/anitty/actions/workflows/release-windows.yml/badge.svg" alt="Release Windows"></a>
    <a href="https://github.com/RecursiveFunctions/anitty/actions/workflows/test.yml"><img src="https://img.shields.io/github/actions/workflow/status/RecursiveFunctions/anitty/test.yml?branch=windows&label=tests" alt="Tests"></a>
    <br />
    <a href="https://github.com/RecursiveFunctions/anitty/releases">Releases</a>
    ·
    <a href="#quickstart">Quickstart</a>
    ·
    <a href="docs/README.md">Docs</a>
    ·
    <a href="#recent-changes">Recent Changes</a>
    ·
    <a href="#installation">Installation</a>
    ·
    <a href="#configuration">Configuration</a>
    ·
    <a href="#keybindings">Keybindings</a>
    ·
    <a href="#building">Building</a>
    ·
    <a href="CHANGELOG.md">Changelog</a>
    ·
    <a href="dist/windows/README-windows.md">Windows Notes & Known Issues</a>
  </p>
</p>

<p align="center">
  <img src="images/windows/anitty-tabs-and-splits.png" alt="Anitty on Windows with tabs and split panes" width="860" />
</p>

## Quickstart

1. Download `Anitty-Windows-Setup-x64-avx2.exe` (or `Anitty-Windows-Setup-x64.exe` for pre-2013 CPUs) from the [Releases page](https://github.com/RecursiveFunctions/anitty/releases) and run it (no admin rights required).
2. Launch Anitty and press `ctrl+,` to open `%APPDATA%\ghostty\config.ghostty`. Press `ctrl+shift+,` to reload changes live.
3. Press `ctrl+shift+p` to open the Command Palette for live toggles (vertical tabs, opacity/blur, cursor style, split behavior) and **Check for Updates**.
4. Use `ctrl+shift+t` for tabs, `ctrl+shift+o` / `ctrl+shift+e` for splits, and `ctrl+shift+f` to search scrollback.

### Feature Documentation

Full feature guides live in [`docs/`](docs/README.md) (mirrored to the GitHub Wiki):

| Guide | Topics |
| --- | --- |
| [Quickstart](docs/Quickstart.md) | Install options, starter config, core shortcuts, and updating |
| [Configuration](docs/Configuration.md) | Windows config lookup order, `key = value` syntax, includes, and Windows options |
| [Keybindings](docs/Keybindings.md) | Default shortcuts, custom bindings, chords, and Windows `global:` hotkeys |
| [Themes and Fonts](docs/Themes-and-Fonts.md) | Bundled themes, auto light/dark switching, font discovery, and color emoji |
| [Tabs and Splits](docs/Tabs-and-Splits.md) | Top and vertical tab bars, Tab Overview, split panes, session restore, and undo/redo |
| [Command Palette and Overlays](docs/Command-Palette-and-Overlays.md) | Live runtime toggles, Quick Terminal, Search Overlay, and Terminal Inspector |
| [Shells, SSH, and CLI](docs/Shells-SSH-and-CLI.md) | Shell detection, PowerShell/cmd integration, `+ssh` terminfo, and all `+action` commands |
| [Windows Features and Runtime](docs/Windows-Features-and-Runtime.md) | DWM blur, Secure Input, notifications, clipboard/URL safety, Mesa3D fallback, ConPTY, and crash reports |
| [Terminal Protocols](docs/Terminal-Protocols.md) | Kitty graphics, keyboard, clipboard, notifications, styled underlines, OSC extensions, and ConPTY caveats |
| [Building from Source](docs/Building-from-Source.md) | Zig/MSVC setup, debug builds, tests, `make-zip.ps1`, and Inno Setup installers |
| [Troubleshooting](docs/Troubleshooting.md) | Common fixes, logs, crash dumps, and known Windows/ConPTY limitations |

### Screenshots

| Command Palette (`ctrl+shift+p`) | Tab Overview | Vertical Tabs |
| --- | --- | --- |
| ![Anitty Command Palette](images/windows/anitty-command-palette.png) | ![Anitty Tab Overview](images/windows/anitty-tab-overview.png) | ![Anitty Vertical Tabs](images/windows/anitty-vertical-tabs.png) |

## Recent Changes

[`v1.4.1`](https://github.com/RecursiveFunctions/anitty/releases/tag/v1.4.1) (Dec 22, 2026):

- Switched releases to standard semantic versioning (`vX.Y.Z`) and updated bundled iTerm2 color schemes from upstream Ghostty.
- Fixed Kitty graphics image cleanup, pre-decode storage limits, scaled image clipping, and premature GPU unload for visible images.
- Improved terminal emulation for 80/132-column mode switches, alt-screen protected cell clearing, primary cursor saving on alt-screen entry, scrollback page growth, child environment token isolation, CLI error reporting, and surface shutdown queue cleanup.

Previous: [`1.4.1-windows.19238.g1ef18ec`](https://github.com/RecursiveFunctions/anitty/releases/tag/windows-v1.4.1-windows.19238.g1ef18ec) (Dec 12, 2026):

- Added vertical tabs (`windows-tabs-location = left` or `right`), expanded Command Palette toggles (`Ctrl+Shift+P`), `last_active_tab`, right-click Copy URL, `split-focus-click-through`, and `anitty +toggle-quick-terminal`.
- Sped up startup font prewarming and UI painting, and bundled Mesa3D fallback in `bin\mesa\` so GPU-less VMs and RDP sessions launch without hardware OpenGL 4.3.
- Skipped close confirmation prompts for plain shells without active running commands, fixed multi-page reflow and scroll-region wrapping, fixed skin-tone emoji width, and restricted HTML export links to safe URL schemes.

Full history: [`CHANGELOG.md`](CHANGELOG.md).

## Installation

Grab the latest build from the [Releases page](https://github.com/RecursiveFunctions/anitty/releases) (for official macOS and Linux Ghostty builds, see [ghostty.org/download](https://ghostty.org/download)).

### Installer

Run `Anitty-Windows-Setup-x64-avx2.exe` (recommended for 2013+ AVX2 CPUs) or `Anitty-Windows-Setup-x64.exe` (baseline compatibility). It installs per-user into `%LOCALAPPDATA%\Programs\Anitty` without requiring admin rights, adds a Start menu shortcut, and optionally adds **"Open Anitty here"** to the Explorer context menu.

```powershell
# Silent install / uninstall
Anitty-Windows-Setup-x64-avx2.exe /VERYSILENT /CURRENTUSER [/DIR="C:\path"] [/TASKS="contextmenu"]
"%LOCALAPPDATA%\Programs\Anitty\unins000.exe" /VERYSILENT
```

### Portable zip

Extract `Anitty-Windows-x64-avx2.zip` (or `Anitty-Windows-x64.zip`) anywhere and run `anitty\bin\anitty.exe`. Keep the folder structure intact so Anitty can find its bundled `conpty.dll`, themes, shell integration scripts, and terminfo under `share\`.

### Updating

Open the Command Palette (`ctrl+shift+p`) and run **Check for Updates** to download (automatically choosing `-avx2` on AVX2 CPUs), verify (`SHA256SUMS.txt`), and install the latest release in place.

## Configuration

Anitty reads `%APPDATA%\ghostty\config.ghostty` (or `%APPDATA%\ghostty\config`) for full configuration compatibility and creates a commented template on first run. If `XDG_CONFIG_HOME` is set, it takes precedence.

- `ctrl+,` opens the config in your default editor
- `ctrl+shift+,` reloads config
- Full option reference: [ghostty.org/docs/config](https://ghostty.org/docs/config)

Windows-only tab layout options:

```ini
# top (default), left, or right
windows-tabs-location = left
# Sidebar width in logical pixels, clamped to 140-480
windows-vertical-tabs-width = 220
```

Vertical tab sidebars support close/new-tab controls, drag reordering, wheel scrolling, and automatically keep the active tab visible.

If `command` is not set, Anitty starts the first shell it finds:
1. `pwsh.exe` (PowerShell 7)
2. `powershell.exe` (Windows PowerShell 5.1)
3. `cmd.exe`

Shell integration is injected automatically for PowerShell and `cmd.exe`. To use another shell, set `command` using forward slashes (or the `direct:` prefix):

```ini
command = C:/msys64/usr/bin/fish.exe -l
```

## Keybindings

| Keys                            | Action                     |
| ------------------------------- | -------------------------- |
| `ctrl+shift+c` / `ctrl+ins`     | Copy                       |
| `ctrl+shift+v`                  | Paste                      |
| `shift+ins` / middle-click      | Paste selection            |
| `ctrl+shift+t`                  | New tab                    |
| `ctrl+shift+n`                  | New window                 |
| `ctrl+shift+w`                  | Close surface / tab        |
| `alt+1` ... `alt+8`, `alt+9`    | Switch to tab N / last tab |
| `ctrl+tab` / `ctrl+shift+tab`   | Next / previous tab        |
| `ctrl+shift+o` / `ctrl+shift+e` | Split right / split down   |
| `ctrl+alt+arrow`                | Focus adjacent split       |
| `ctrl+shift+p`                  | Command Palette            |
| `ctrl+shift+f`                  | Search scrollback          |
| `ctrl+shift+i`                  | Terminal Inspector         |
| `f11`                           | Toggle fullscreen          |
| `ctrl+shift+q`                  | Quit                       |

Run `anitty +list-keybinds --default` from a console for the complete list.

## Building

Requires Zig `0.17.0+` (matching `minimum_zig_version` in `build.zig.zon`), Visual Studio 2022 Build Tools (C++ & Windows 11 SDK), PowerShell 5.1+, and [Inno Setup 6](https://jrsoftware.org/isinfo.php) if building the installer.

```powershell
# Debug build (zig-out\bin\anitty.exe)
zig build -Dapp-runtime=win32

# Run Win32 unit tests
zig build test -Dapp-runtime=win32 -Dtest-filter=win32

# Release build + portable zip + installer
zig build -Dapp-runtime=win32 -Doptimize=ReleaseFast -Dcpu=baseline -Dversion-string=1.4.1 -p build/release
pwsh -File dist/windows/make-zip.ps1 -Prefix build/release -Version 1.4.1
ISCC.exe /DAppVersion=1.4.1 /DSourceDir=dist\windows\out\staging\anitty /DOutputDir=dist\windows\out dist\windows\installer\anitty.iss
```

For logs, crash dumps, bundled ConPTY details, [code signing policy](dist/windows/README-windows.md#code-signing-policy), and known platform limitations, see [`dist/windows/README-windows.md`](dist/windows/README-windows.md).

## Why "Anitty"?

> [!NOTE]
> **Anito** (ancestral spirits) + **TTY** (teletypewriter) = **Anitty**

| Part | Origin | Meaning |
| --- | --- | --- |
| **Anito** | Filipino | Ancestral and nature spirits |
| **TTY** | Unix | Teletypewriter, the classic terminal device |

**Anitty** is a portmanteau of **Anito**, the Filipino term for ancestral spirits, and **TTY** (teletypewriter). Since this is an unofficial Win32 fork rather than an official Ghostty release, the name keeps the spirit theme as a nod to its upstream lineage while standing on its own.

## License

MIT, see [`LICENSE`](LICENSE).

## Credits

- Upstream terminal core: [`ghostty-org/ghostty`](https://github.com/ghostty-org/ghostty) by Mitchell Hashimoto and contributors.
- Initial Win32 runtime (`src/apprt/win32/`), WGL setup, and packaging scripts: [`phalladar/ghostty-windows`](https://github.com/phalladar/ghostty-windows) by Josh Auriemma.
