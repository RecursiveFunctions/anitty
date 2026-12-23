# Windows Features and Runtime

## Desktop Integration and Visual Chrome

| Feature | Details |
| --- | --- |
| Titlebar & backdrop | Supports dark, light, and `ghostty` (palette-tinted) titlebars plus DWM backdrop blur and `background-opacity` transparency |
| Bell feedback | Configurable audio bell, taskbar attention flash, title indicator, and `DWMWA_BORDER_COLOR` window border flash |
| Secure Input | `toggle_secure_input` / `auto-secure-input` excludes the window from screen capture (`SetWindowDisplayAffinity`) and displays a lock indicator |
| Taskbar progress | Supports OSC `9;4` progress bars directly on the Windows taskbar icon |
| Notifications | Native WinRT toast notifications with tray balloon fallback and `command_finished` alerts |
| Explorer & taskbar | Installer registers Jump List entries and the **Open Anitty here** folder/drive context menu (under **Show more options** on Windows 11) |
| Drag and drop | Drop files or folders onto a terminal surface to paste quoted paths |
| Per-Monitor DPI | PerMonitorV2 DPI awareness with live reflow across mixed-DPI displays |

## Window Controls, Overlays, and Productivity

| Feature | Action or Config | Details |
| --- | --- | --- |
| **Always on top** | `toggle_window_float_on_top` | Pin the active Anitty window above other Windows applications |
| **Global show / hide** | `toggle_visibility` | Hide or restore all Anitty windows (pairs well with a `global:` hotkey) |
| **Borderless mode** | `toggle_window_decorations` | Toggle native Win32 window frame and titlebar decorations at runtime |
| **Quick opacity toggle** | `toggle_background_opacity` | Flip between configured `background-opacity` and opaque `1.0` |
| **Read-only mode** | `toggle_readonly` | Lock a terminal surface against accidental keyboard input and show a read-only overlay indicator |
| **Scrollback export** | `write_scrollback_file` | Export terminal screen or scrollback buffer through a native Windows Save dialog (also available in Command Palette) |
| **Surface overlays** | `resize-overlay`, `scrollbar` | Shows cell dimensions while resizing (`resize-overlay-position`, `resize-overlay-duration`), active key-chord/key-table prompts, child-exited banners, and an overlay scrollbar |

### Long-Running Command Notifications

Anitty can ring the bell or send a native Windows notification when a shell command finishes after running longer than a threshold:

```ini
# never (default), unfocused, or always
notify-on-command-finish = unfocused

# Minimum command duration before alerting (default: 5s)
notify-on-command-finish-after = 10s

# bell, notify, or both
notify-on-command-finish-action = bell,notify
```

## Clipboard and URL Safety

- Copies both `CF_UNICODETEXT` and `CF_HTML` formatted text.
- Right-clicking a detected URL or OSC 8 hyperlink offers **Copy URL**.
- Unsafe multi-line pastes and untrusted external URLs prompt for confirmation before acting.
- OSC 8 links allow `http`, `https`, `mailto`, and non-executable local `file` URLs.
- `copy-on-select = primary` uses an internal selection buffer (`shift+ins` or middle-click); set `copy-on-select = clipboard` to also copy selections to the Windows clipboard.
- OSC 52 clipboard writes work; OSC 52 reads are not forwarded by Windows ConPTY.

## OpenGL 4.3 and Mesa3D VM Fallback

Release packages probe the system OpenGL driver first so NVIDIA, AMD, and Intel GPUs run on native hardware OpenGL 4.3. If the system only exposes GDI Generic OpenGL 1.1 or lacks OpenGL 4.3 Core (common in Hyper-V, Azure Virtual Desktop, and RDP sessions), Anitty automatically loads the bundled Mesa3D DLLs in `bin\mesa\` (rendering via D3D12/WARP or LLVMpipe).

| Environment Variable | Effect |
| --- | --- |
| `ANITTY_OPENGL_DRIVER=mesa` | Force the bundled `bin\mesa\` driver |
| `ANITTY_OPENGL_DRIVER=system` | Force the system OpenGL driver |
| `GHOSTTY_WIN32_PRESENTER=d3d11` or `warp` | Use the optional DXGI swapchain presenter |

## Bundled ConPTY

Release zips and installers bundle `conpty.dll` and `OpenConsole.exe` from Microsoft's `Microsoft.Windows.Console.ConPTY` package next to `anitty.exe`. This prevents the inbox Windows `conhost.exe` from repainting the screen and garbling reflowed lines on window resize.

## In-App Updater and Release Channels

Anitty publishes tagged stable releases using independent semantic versioning (`vX.Y.Z`, with the upstream Ghostty base shown in `anitty --version` and release notes) plus a rolling `nightly` pre-release updated on `windows` branch pushes.

Run **Check for Updates** from the Command Palette (`ctrl+shift+p`). Anitty compares the running version against the latest stable GitHub Release (`vX.Y.Z`), downloads `SHA256SUMS.txt` and the matching installer or portable zip (choosing `-avx2` automatically on AVX2 CPUs), verifies the SHA-256 hash, and installs in place.

## Logs and Crash Reports

Capture runtime logs by redirecting stderr:

```powershell
Start-Process anitty.exe -RedirectStandardError "$env:TEMP\anitty.log"
```

On a crash, Anitty writes a local `.dmp` minidump (and `.txt` panic message for Zig panics) to `%LOCALAPPDATA%\ghostty\crash` without uploading anything. Run `anitty +crash-report` to list saved dumps.
