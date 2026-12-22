# Anitty Documentation

Anitty is an unofficial native Win32 terminal emulator forked from [Ghostty](https://github.com/ghostty-org/ghostty). It renders with OpenGL 4.3 (with an automatic Mesa3D fallback for VMs and Remote Desktop) and runs Windows shells through a bundled ConPTY runtime.

> [!NOTE]
> This `docs/` folder is the single source of truth for Anitty feature documentation and is automatically mirrored to the GitHub Wiki on pushes to `windows`.

![Anitty on Windows with vertical tabs and split panes](../images/windows/anitty-tabs-and-splits.png)

## Guides

| Page | Covers |
| --- | --- |
| [Quickstart](Quickstart.md) | Installing, first config, essential shortcuts, and in-app updates |
| [Tabs and Splits](Tabs-and-Splits.md) | Horizontal and vertical tabs, Tab Overview, split panes, session restore, and undo/redo |
| [Command Palette and Overlays](Command-Palette-and-Overlays.md) | Command Palette runtime toggles, Quick Terminal, Search Overlay, and Terminal Inspector |
| [Shells, SSH, and CLI](Shells-SSH-and-CLI.md) | Shell auto-detection, PowerShell/cmd shell integration, remote `xterm-ghostty` SSH setup, and `+action` CLI reference |
| [Windows Features and Runtime](Windows-Features-and-Runtime.md) | Titlebar theming, DWM blur, Secure Input, notifications, clipboard/URL safety, OpenGL/Mesa3D fallback, ConPTY, and crash reports |

## Architecture Overview

```mermaid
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
| [CHANGELOG.md](../CHANGELOG.md) | Release history (`vX.Y.Z` semantic versioning) |
| [Ghostty Config Reference](https://ghostty.org/docs/config) | Full upstream configuration option reference |
