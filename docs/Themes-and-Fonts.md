# Themes and Fonts

## Color Themes

Anitty bundles the upstream Ghostty / iTerm2 color scheme collection under `share\ghostty\themes`.

```powershell
# Preview and browse all installed themes in a TUI
anitty +list-themes
```

Select a theme by name in `config.ghostty`:

```ini
theme = TokyoNight
```

### Automatic Light and Dark Switching

Specify both a dark and light theme to follow the Windows system appearance automatically:

```ini
theme = dark:TokyoNight,light:TokyoNight Day
```

### Custom Themes

Place custom theme files in `%APPDATA%\ghostty\themes\<ThemeName>` (or `%XDG_CONFIG_HOME%\ghostty\themes\<ThemeName>`), using standard `background`, `foreground`, `cursor-color`, `selection-background`, and `palette = 0=#...` keys, then reference `<ThemeName>` with `theme = <ThemeName>`.

### Titlebar and Chrome Tinting

Set `window-theme = ghostty` (or run **Switch to Ghostty Appearance** from the Command Palette) to tint the Win32 titlebar, tab bar, and overlays using your terminal palette instead of the default system chrome.

## Fonts on Windows

Anitty discovers fonts from both the Windows system font directory (`C:\Windows\Fonts`) and your per-user font folder (`%LOCALAPPDATA%\Microsoft\Windows\Fonts`), including TrueType Collections (`.ttc`) and variable font instances.

```powershell
# List all font families Anitty can load
anitty +list-fonts

# Check which font face renders a specific codepoint
anitty +show-face --cp=0x1F600
```

Configure primary and fallback families:

```ini
font-family = JetBrains Mono
font-family = Cascadia Mono
font-size = 11

# Optional: disable or enable OpenType ligatures/features
font-feature = -calt
```

## Emoji and Script Fallback

- **Color emoji:** Anitty ships with Noto Color Emoji so multi-codepoint emoji, flags, and skin-tone modifiers render in full color at the proper cell width.
- **Segoe UI Emoji:** Windows' built-in `Segoe UI Emoji` (COLR format) is discovered if explicitly selected, but currently renders in grayscale.
- **Bitmap fonts:** Legacy `.fon` bitmap fonts are skipped during font discovery.
- **Per-script fallback:** Missing glyphs automatically fall back across installed Windows fonts without blanking the row if a deferred face fails to load.
