# Tabs and Splits

## Horizontal and Vertical Tabs

Anitty uses a horizontal top tab bar by default and also supports a left or right vertical tab sidebar.

| Top Tab Bar | Vertical Tab Sidebar (`windows-tabs-location = left`) |
| --- | --- |
| ![Anitty top tab bar and split panes](../images/windows/anitty-tabs-and-splits.png) | ![Anitty vertical tab sidebar](../images/windows/anitty-vertical-tabs.png) |

```ini
# top (default), left, or right
windows-tabs-location = left

# Sidebar width in logical pixels (clamped to 140-480)
windows-vertical-tabs-width = 220

# always, auto (2+ tabs), or never
window-show-tab-bar = auto
```

You can also switch layouts or resize the vertical sidebar live from the Command Palette (`ctrl+shift+p`) without editing your config file.

| Tab Feature | Behavior |
| --- | --- |
| Drag reordering | Drag tabs along the top bar or vertical sidebar to reorder |
| Tear-off | Drag a tab out of the bar to detach it into its own window |
| Wheel scrolling | Scroll over the tab bar when many tabs are open; active tab auto-scrolls into view |
| Recent tab toggle | Bind `last_active_tab` to flip between your two most recently focused tabs |
| Smart close prompt | Closing a tab or split only prompts when shell integration detects an active running command |

## Tab Overview

![Anitty Tab Overview grid](../images/windows/anitty-tab-overview.png)

Tab Overview displays all open tabs in a searchable grid of cards with titles, close buttons, and a New Tab button. Open it from the Command Palette (`Toggle Tab Overview`) or bind `toggle_tab_overview`.

## Split Panes

Splits arrange multiple terminal surfaces inside a single tab.

| Action | Default Keybind or Config |
| --- | --- |
| Split right | `ctrl+shift+o` |
| Split down | `ctrl+shift+e` |
| Focus adjacent split | `ctrl+alt+arrow` |
| Resize split | Drag the divider between panes, or bind `resize_split` |
| Equalize splits | Bind `equalize_splits` or run from Command Palette |
| Zoom split | Bind `toggle_split_zoom` or run from Command Palette |

Split behavior options:

```ini
# Dim inactive splits (values below 1.0 enable dimming)
unfocused-split-opacity = 0.8

# Focus splits automatically on mouse hover
focus-follows-mouse = false

# False (default) focuses an inactive split without forwarding the click to the app
split-focus-click-through = false
```

All three split options can also be toggled live in the Command Palette.

## Renaming Tabs and Windows

Bind the interactive title prompt actions (or run them from the Command Palette) to rename a tab, window, or surface on the fly, or copy the active title:

```ini
keybind = ctrl+shift+r=prompt_tab_title
keybind = ctrl+alt+r=prompt_window_title
```

Supported title actions: `prompt_tab_title`, `prompt_window_title`, `prompt_surface_title`, and `copy_title_to_clipboard`.

## Session Restore, Undo, and Stay-Alive

Anitty persists window, tab, and split layouts across restarts and keeps a timed undo/redo stack for closed tabs and splits.

```ini
# Save and restore window/tab/split state: default, never, or always
window-save-state = always

# How long closed tabs/splits remain undoable (default: 5s)
undo-timeout = 10s

# Optional: keep Anitty running after closing the last window (or delay exit)
quit-after-last-window-closed = false
quit-after-last-window-closed-delay = 5m
```

| Action or Option | Purpose |
| --- | --- |
| `window-save-state` | Controls automatic session persistence (`default`, `never`, `always`) |
| `undo` / `redo` | Restore or re-close recently closed tabs and splits within `undo-timeout` |
| `quit-after-last-window-closed` | Keep the background process alive (for instant Quick Terminal or IPC launches) or exit after `quit-after-last-window-closed-delay` |
