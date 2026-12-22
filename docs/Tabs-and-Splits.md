# Tabs and Splits

## Horizontal and Vertical Tabs

Anitty uses a horizontal top tab bar by default and also supports an optional left or right vertical tab sidebar.

| Default Top Tab Bar | Optional Vertical Tab Sidebar (`windows-tabs-location = left`) |
| --- | --- |
| ![Anitty default top tab bar and split panes](../images/windows/anitty-tabs-and-splits.png) | ![Anitty optional vertical tab sidebar](../images/windows/anitty-vertical-tabs.png) |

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

## Session Restore and Undo

Anitty persists window/session state (`SessionState`) and tracks undo/redo history for closed tabs and splits so you can recover accidentally closed workspaces.
