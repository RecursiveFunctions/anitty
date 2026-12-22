# Keybindings

Anitty's default keybindings match Ghostty on Linux, except fullscreen uses `f11`.

## Default Windows Keybindings

| Keys | Action |
| --- | --- |
| `ctrl+shift+c` / `ctrl+ins` | Copy selection |
| `ctrl+shift+v` | Paste from clipboard |
| `shift+ins` / middle-click | Paste internal primary selection |
| `ctrl+shift+p` | Open Command Palette |
| `ctrl+shift+f` | Open scrollback Search Overlay |
| `ctrl+shift+i` | Open Terminal Inspector |
| `ctrl+shift+t` | New tab |
| `ctrl+shift+n` | New window |
| `ctrl+shift+w` | Close split or tab |
| `alt+1` ... `alt+8`, `alt+9` | Switch to tab 1..8 / last tab |
| `ctrl+tab` / `ctrl+shift+tab` | Next / previous tab |
| `ctrl+pgdn` / `ctrl+pgup` | Next / previous tab |
| `ctrl+shift+o` / `ctrl+shift+e` | Split right / split down |
| `ctrl+alt+arrow` | Focus adjacent split |
| `ctrl+,` / `ctrl+shift+,` | Open config / reload config |
| `f11` | Toggle fullscreen |
| `ctrl+shift+q` | Quit Anitty |

Run `anitty +list-keybinds --default` from a console for the full default table, or `anitty +list-actions` to list every bindable action.

## Custom Keybinds

Add `keybind = <trigger>=<action>` entries to `config.ghostty`:

```ini
# Toggle between your two most recently focused tabs
keybind = ctrl+shift+tab=last_active_tab

# Open Tab Overview directly
keybind = ctrl+shift+g=toggle_tab_overview

# Zoom and equalize split panes
keybind = ctrl+shift+z=toggle_split_zoom
keybind = ctrl+shift+equal=equalize_splits

# Unbind an existing shortcut
keybind = ctrl+shift+q=unbind
```

### Keybind Prefixes

| Prefix | Behavior |
| --- | --- |
| `global:` | Register a system-wide Windows hotkey (works even when Anitty is unfocused) |
| `all:` | Apply the action to all terminal surfaces instead of only the active one |
| `unconsumed:` | Perform the action and still forward the key event to the running shell |
| `performable:` | Only consume the key if the action can actually be performed right now |

### Key Sequences (Chords)

Chain triggers with `>` to build tmux-style leader bindings:

```ini
keybind = ctrl+a>v=new_split:right
keybind = ctrl+a>s=new_split:down
keybind = ctrl+a>z=toggle_split_zoom
```

## Global Hotkeys on Windows

Bindings prefixed with `global:` are registered with Win32 `RegisterHotKey` (`MOD_NOREPEAT`), supporting `ctrl`, `alt`, `shift`, and `super` (the Windows key) combined with letters, digits, function keys (`f1`..`f24`), punctuation, and navigation keys.

Common example for toggling the drop-down Quick Terminal from anywhere in Windows:

```ini
keybind = global:ctrl+grave_accent=toggle_quick_terminal
```

> [!NOTE]
> If another Windows application already registered the same global hotkey, `RegisterHotKey` will fail and log a warning. Pick a different modifier combo or check stderr logs if a global binding does not fire.

For advanced trigger syntax and full action documentation, see the [Ghostty Keybindings Reference](https://ghostty.org/docs/config/keybind).
