<p align="center">
  <img src="../images/windows/anitty-icon.png" alt="Anitty" width="96" />
</p>

<h1 align="center">Anitty Docs</h1>

<p align="center">
  Fast, native, feature-rich Win32 terminal emulator forked from <a href="https://github.com/ghostty-org/ghostty">Ghostty</a>.
  <br />
  <a href="https://github.com/RecursiveFunctions/anitty/releases"><img src="https://img.shields.io/github/v/release/RecursiveFunctions/anitty?label=release&color=33ad32&labelColor=1c601c" alt="Latest Release" /></a>
  <a href="https://github.com/RecursiveFunctions/anitty/blob/windows/LICENSE"><img src="https://img.shields.io/badge/license-MIT-33ad32?labelColor=1c601c" alt="License: MIT" /></a>
  <img src="https://img.shields.io/badge/platform-Windows%20x64-33ad32?labelColor=1c601c" alt="Platform: Windows x64" />
  <br />
  <a href="https://github.com/RecursiveFunctions/anitty/releases">Download</a>
  ·
  <a href="Quickstart.md">Quickstart</a>
  ·
  <a href="Tabs-and-Splits.md">Tabs &amp; Splits</a>
  ·
  <a href="Command-Palette-and-Overlays.md">Command Palette</a>
  ·
  <a href="Shells-SSH-and-CLI.md">Shells &amp; CLI</a>
  ·
  <a href="Windows-Features-and-Runtime.md">Runtime</a>
</p>

## Get Started

Install Anitty and run. Zero configuration is required to get up and running, with OpenGL 4.3 hardware rendering, an automatic Mesa3D fallback for VMs and Remote Desktop, and a bundled ConPTY runtime.

### Installation Instructions

Ready-to-run per-user installers and portable zips for Windows x64 (AVX2 and baseline), or build from source with Zig.

- [Download Latest Release](https://github.com/RecursiveFunctions/anitty/releases)
- [Quickstart Guide](Quickstart.md)
- [Build from Source](../README.md#building)

![Anitty on Windows with tabs and split panes](../images/windows/anitty-tabs-and-splits.png)

---

## Featured Documentation

| Guide | Covers |
| --- | --- |
| [**Quickstart**](Quickstart.md) | Installing Anitty, starter config, core shortcuts, and in-app updates |
| [**Configuration**](Configuration.md) | Windows config lookup order, `key = value` syntax, `config-file` includes, CLI flags, and Windows options |
| [**Keybindings**](Keybindings.md) | Default Windows shortcuts, custom `keybind` rules, chords, and system-wide `global:` hotkeys |
| [**Themes and Fonts**](Themes-and-Fonts.md) | Bundled themes, auto light/dark switching, custom themes, Windows font discovery, and color emoji |
| [**Tabs and Splits**](Tabs-and-Splits.md) | Horizontal and vertical tab sidebars, Tab Overview, split panes, session restore, and undo/redo |
| [**Command Palette and Overlays**](Command-Palette-and-Overlays.md) | Live Win32 runtime toggles, Quick Terminal, Search Overlay, and Terminal Inspector |
| [**Shells, SSH, and CLI**](Shells-SSH-and-CLI.md) | Shell auto-detection, PowerShell and cmd integration, remote `xterm-ghostty` SSH setup, and `+action` CLI reference |
| [**Windows Features and Runtime**](Windows-Features-and-Runtime.md) | Titlebar theming, DWM blur, Secure Input, notifications, clipboard and URL safety, OpenGL/Mesa3D fallback, ConPTY, and crash reports |
| [**Terminal Protocols**](Terminal-Protocols.md) | Kitty graphics, keyboard, clipboard, notifications, pointer shapes, styled underlines, OSC extensions, and ConPTY caveats |
| [**Building from Source**](Building-from-Source.md) | Zig/MSVC toolchain setup, debug builds, unit tests, `make-zip.ps1`, and Inno Setup installers |
| [**Troubleshooting**](Troubleshooting.md) | Common fixes, stderr logging, crash minidumps, and known Windows/ConPTY limitations |

---

## Architecture Overview

```mermaid
%%{init: {'theme': 'base', 'themeVariables': {'primaryColor': '#1c601c', 'primaryTextColor': '#c3eac3', 'primaryBorderColor': '#87d486', 'lineColor': '#33ad32', 'secondaryColor': '#174d17', 'tertiaryColor': '#093d09', 'background': '#093d09'}}}%%
flowchart LR
    UI[Win32 App & Overlays] --> Core[Ghostty Core & VT Parser]
    Core --> PTY[Bundled ConPTY / OpenConsole]
    PTY --> Shell[pwsh / PowerShell / cmd / Custom]
    Core --> GL[OpenGL 4.3 WGL Renderer]
    GL --> GPU[Hardware GPU Driver]
    GL -. fallback .-> Mesa[bin/mesa Mesa3D D3D12/WARP]
```

## Why "Anitty"?

> [!NOTE]
> **Anito** (ancestral spirits) + **TTY** (teletypewriter) = **Anitty**

| Part | Origin | Meaning |
| --- | --- | --- |
| **Anito** | Filipino | Ancestral and nature spirits |
| **TTY** | Unix | Teletypewriter, the classic terminal device |

**Anitty** is a portmanteau of **Anito**, the Filipino term for ancestral spirits, and **TTY** (teletypewriter). Since this is an unofficial Win32 fork rather than an official Ghostty release, the name keeps the spirit theme as a nod to its upstream lineage while standing on its own.

## Other References

| Document | Purpose |
| --- | --- |
| [README.md](../README.md) | Project overview, Quickstart, and build commands |
| [dist/windows/README-windows.md](../dist/windows/README-windows.md) | Packaging details, troubleshooting, known limitations, and code signing policy |
| [CONTRIBUTING.md](../CONTRIBUTING.md) | Contribution guidelines, PR checklist, and AI usage policy |
| [CHANGELOG.md](../CHANGELOG.md) | Release history (`vX.Y.Z` semantic versioning) |
| [Ghostty Config Reference](https://ghostty.org/docs/config) | Full upstream configuration option reference |

> [!TIP]
> This documentation lives in [`docs/`](../docs/README.md) as the single source of truth and is mirrored automatically to the GitHub Wiki on pushes to `windows`.
