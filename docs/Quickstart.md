# Quickstart

## 1. Install Anitty

Download the latest release from [GitHub Releases](https://github.com/RecursiveFunctions/anitty/releases):

| Package | Best For |
| --- | --- |
| `Anitty-Windows-Setup-x64-avx2.exe` | Most 2013+ x64 CPUs (recommended installer) |
| `Anitty-Windows-Setup-x64.exe` | Older x64 CPUs without AVX2 |
| `Anitty-Windows-x64-avx2.zip` | Portable install on AVX2 CPUs (no Start menu shortcut) |
| `Anitty-Windows-x64.zip` | Portable install on baseline x64 CPUs |

The installer installs per-user into `%LOCALAPPDATA%\Programs\Anitty` without admin privileges, creates a Start menu shortcut, and optionally adds **Open Anitty here** to the Explorer folder context menu.

```powershell
# Optional silent install
Anitty-Windows-Setup-x64-avx2.exe /VERYSILENT /CURRENTUSER /TASKS="contextmenu"
```

> [!TIP]
> If you use the portable zip, keep `bin\` and `share\` in their original folder layout so Anitty can find bundled `conpty.dll`, `bin\mesa\`, themes, shell integration scripts, and terminfo.

## 2. Configure Anitty

Anitty reads `%APPDATA%\ghostty\config.ghostty` (or `%XDG_CONFIG_HOME%\ghostty\config.ghostty` when set) and writes a commented template on first launch.

- Press `ctrl+,` to open the config file in your default editor.
- Press `ctrl+shift+,` to reload changes immediately without restarting.
- Run `anitty +validate-config` in a console to check for syntax errors.

Starter example:

```ini
font-family = JetBrains Mono
font-size = 11
theme = TokyoNight
windows-tabs-location = left
windows-vertical-tabs-width = 220
background-opacity = 0.95
background-blur = true
```

## 3. Core Shortcuts

| Keys | Action |
| --- | --- |
| `ctrl+shift+p` | Open Command Palette |
| `ctrl+shift+t` / `ctrl+shift+w` | New tab / close tab or split |
| `ctrl+shift+o` / `ctrl+shift+e` | Split right / split down |
| `ctrl+alt+arrow` | Move focus between splits |
| `ctrl+shift+f` | Search scrollback |
| `ctrl+shift+c` / `ctrl+shift+v` | Copy / paste |
| `ctrl+,` / `ctrl+shift+,` | Open config / reload config |
| `f11` | Toggle fullscreen |

Run `anitty +list-keybinds --default` from a console for the complete default keybinding table.

## 4. Keep Up to Date

Open the Command Palette (`ctrl+shift+p`) and run **Check for Updates**. Anitty checks GitHub Releases, automatically selects the `-avx2` or baseline package matching your CPU and install type (installer vs portable zip), verifies `SHA256SUMS.txt`, and updates in place.
