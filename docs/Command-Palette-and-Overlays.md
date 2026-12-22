# Command Palette and Overlays

## Command Palette (`ctrl+shift+p`)

![Anitty Command Palette with Win32 runtime toggles](../images/windows/anitty-command-palette.png)

The Command Palette fuzzy-searches three kinds of entries:

1. Open terminal surfaces (`Focus: <title>`) to jump directly to any tab or split across windows.
2. Ghostty keybind actions (including `Toggle Quick Terminal`, `Previous Tab`, `Next Tab`, `Jump to Previous/Next Prompt`, and scrollback file export).
3. Live Win32 runtime toggles that display their current value and apply immediately.

### Built-in Win32 Runtime Toggles

| Category | Palette Entries |
| --- | --- |
| Tabs | Toggle Vertical Tabs, Vertical Sidebar (Left / Right), Horizontal Bar (Top), Wider / Narrower Vertical Sidebar (+/-40px), Tab Bar Always / Auto / Never |
| Appearance | Switch to Ghostty Appearance (tint titlebar and tab bar with terminal colors), Background Opacity (-10%, +10%, Reset to 100%), Toggle Background Blur, Toggle Scrollbar |
| Cursor | Cursor Style (Block, Bar, Underline, Hollow Block), Toggle Cursor Blink |
| Splits | Toggle Focus Follows Mouse, Toggle Click-Through on Inactive Split, Toggle Unfocused Split Dimming |
| Input & Window | Toggle Copy to Clipboard on Select, Toggle Hide Mouse While Typing, Toggle Step Resize (Snap to Cells) |

## Quick Terminal

Quick Terminal provides a slide-in drop-down terminal window.

- Trigger it from the Command Palette (**Toggle Quick Terminal**), a global keybind (`keybind = global:ctrl+grave_accent=toggle_quick_terminal`), or the CLI (`anitty +toggle-quick-terminal`).
- Configure placement and animation with standard Ghostty options:

```ini
quick-terminal-position = top
quick-terminal-size = 40%
quick-terminal-animation-duration = 0.15
```

## Search Overlay (`ctrl+shift+f`)

The scrollback Search Overlay floats in a corner of the active terminal surface with a live match counter and previous/next navigation buttons. You can drag the overlay to snap it to any of the four corners (`top_left`, `top_right`, `bottom_left`, `bottom_right`).

## Terminal Inspector (`ctrl+shift+i`)

Opens the native Win32 Terminal Inspector window for inspecting terminal state, VT input/output, and rendering diagnostics.
