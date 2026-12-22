# Configuration

Anitty shares Ghostty's configuration engine and zero-configuration philosophy. Most defaults work out of the box, and every option is configured through a plain text file or CLI flags.

## Config File Locations

On Windows, Anitty resolves the configuration directory in this order:

| Priority | Path | Notes |
| --- | --- | --- |
| 1 | `%XDG_CONFIG_HOME%\ghostty\config.ghostty` | Used when `XDG_CONFIG_HOME` is set (`config` in the same folder is also read) |
| 2 | `%APPDATA%\ghostty\config.ghostty` | Default Windows location; created with a commented template on first run |
| 3 | `%LOCALAPPDATA%\ghostty\config.ghostty` | Legacy fallback read only when nothing exists in `%APPDATA%\ghostty` |

Press `ctrl+,` inside Anitty to open your config file (uses the `.ghostty` file association if configured, otherwise `%VISUAL%`, `%EDITOR%`, or Notepad). Press `ctrl+shift+,` to reload changes live without restarting.

> [!NOTE]
> Some options (such as startup window dimensions or initial shell `command`) only apply to new windows or surfaces. Config syntax errors are shown in a dialog at startup and on reload.

## Syntax

Configuration uses `key = value` pairs with lowercase, case-sensitive keys:

```ini
# Comments start with # on their own line
font-family = JetBrains Mono
font-size = 11
theme = TokyoNight

# Quoted and unquoted values are equivalent
font-family = "Cascadia Mono"

# Empty values reset an option to its default
font-family =

# Repeat keys that accept multiple entries
keybind = ctrl+shift+r=reload_config
```

Every config key can also be passed as a CLI flag when launching Anitty:

```powershell
anitty.exe --font-size=12 --background=1a1b26
```

## Splitting Config Across Files

Use `config-file` to include additional files. Relative paths resolve from the directory containing the current config file. Prefix a path with `?` to make it optional (ignored if missing).

```ini
config-file = ?local-overrides.ghostty
config-file = C:/Users/you/dotfiles/ghostty-shared.conf
```

`config-file` entries are processed at the end of the file, so values in included files override keys set earlier in the parent file.

## Windows-Specific Options

Options that only apply to macOS or GTK are safely ignored on Windows. Windows-specific layout options:

| Option | Default | Description |
| --- | --- | --- |
| `windows-tabs-location` | `top` | Tab bar placement: `top`, `left`, or `right` |
| `windows-vertical-tabs-width` | `220` | Vertical tab sidebar width in logical pixels (clamped to `140`..`480`) |

Common Windows desktop options:

```ini
# Titlebar style: system, light, dark, or ghostty (tinted to terminal palette)
window-theme = ghostty

# Transparency and Windows DWM backdrop blur
background-opacity = 0.95
background-blur = true

# Tab bar visibility: always, auto (2+ tabs), or never
window-show-tab-bar = auto

# Split pane behavior
unfocused-split-opacity = 0.8
focus-follows-mouse = false
split-focus-click-through = false
```

## Inspecting and Validating Config

Run these commands from any Windows console:

```powershell
# Check your config file for syntax or value errors
anitty +validate-config

# Print every option with its default value and documentation
anitty +show-config --default --docs

# Explain a single option
anitty +explain-config windows-tabs-location
```

For the complete list of shared Ghostty options, see the [Ghostty Config Reference](https://ghostty.org/docs/config/reference).
