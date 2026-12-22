# Terminal Protocols

Anitty shares Ghostty's VT parser and terminal core, bringing modern Kitty and xterm protocol extensions to native Win32 with OpenGL 4.3 rendering.

![Anitty rendering Kitty graphics, styled underlines, truecolor, and OSC 8 hyperlinks on Windows](../images/windows/anitty-protocols.png)

## Kitty Protocols on Windows

| Protocol | Status on Windows | Details |
| --- | --- | --- |
| **Kitty Graphics Protocol** | Supported | Inline PNG, RGB, and RGBA images rendered via OpenGL 4.3, including animations, clipping, and automatic cleanup of scrolled-off and orphaned images. Supports direct (`t=d`), local file (`t=f`), temp file (`t=t`), and Windows named shared memory (`t=s`) transmission. |
| **Kitty Keyboard Protocol** | Supported | Progressive enhancement flags (disambiguation, event types, modifier encoding) wired through the Win32 keyboard path alongside AltGr, dead keys, and UTF-16 surrogates. |
| **Kitty Clipboard Protocol (OSC 5522)** | Supported (`text/plain`) | Supports `text/plain` clipboard read, write, and available-format listing against the Windows clipboard and internal selection buffer. |
| **Kitty Pointer Shapes (OSC 22)** | Supported | Maps requested pointer shapes dynamically to Win32 cursors per surface. |
| **Kitty Desktop Notifications (OSC 99)** | Supported | Routes notifications to native Windows WinRT toasts with a tray balloon fallback. |
| **Kitty Color Protocol (OSC 21)** | Supported | Dynamic foreground, background, cursor, and palette queries and updates. |
| **Kitty Drag-and-Drop** | Core only (not wired in Win32) | Core VT state is present from upstream Ghostty; Win32 currently handles Explorer drag-and-drop by pasting quoted file paths or text. |

### Windows Security Checks for Kitty Graphics

File (`t=f`), temporary file (`t=t`), and shared memory (`t=s`) transmissions enforce Windows-specific safety checks before and after opening:

| Check | Rejected Inputs |
| --- | --- |
| **UNC paths** | `\\server\share` paths (prevents unintended SMB host resolution and authentication) |
| **Device and NT object paths** | `\\.\`, `\\?\`, and `\??\` paths (prevents opening raw volumes, named pipes, or `GLOBALROOT` objects) |
| **Reserved DOS devices** | `CON`, `PRN`, `AUX`, `NUL`, `COM0`..`COM9`, and `LPT0`..`LPT9` in any path component |
| **Canonical volume check** | Opened files must resolve to a local drive-absolute path (`X:\...`) |
| **Shared memory namespace (`t=s`)** | Only plain single-component names (optional leading `/`) or `Local\<name>` are accepted; `Global\`, `Session\`, path separators, colons, and NUL bytes are rejected |

## Modern VT and OSC Extensions

| Feature | Sequence / Mode | Notes |
| --- | --- | --- |
| **24-bit Truecolor** | `SGR 38;2` / `48;2` | Full RGB foreground and background color rendering |
| **Styled & colored underlines** | `SGR 4:1`..`4:5`, `58:2` | Single, double, curly, dotted, and dashed underlines with independent underline colors |
| **Synchronized output** | Mode `2026` | Batches frame updates to eliminate tearing in TUI apps |
| **Grapheme clustering** | Mode `2027` | Accurate multi-codepoint emoji, flags, and skin-tone cell widths |
| **SGR mouse reporting** | Mode `1006` | Extended mouse coordinates, precision wheel scrolling, and drag tracking |
| **Working directory reporting** | `OSC 7` | Reports Windows paths so new tabs and splits inherit the current directory |
| **Hyperlinks** | `OSC 8` | Allows `http`, `https`, `mailto`, and non-executable local `file` URLs; supports Ctrl+click and right-click **Copy URL** |
| **Taskbar progress** | `OSC 9;4` | Displays normal, error, paused, and indeterminate progress directly on the Windows taskbar icon |
| **Semantic prompt marks** | `OSC 133` | Powers `jump_to_prompt`, command exit status tracking, and smart close confirmation |
| **Clipboard writes** | `OSC 52` | Writes to the Windows clipboard (with configurable confirmation) |

## Windows and ConPTY Caveats

> [!NOTE]
> **OSC 52 clipboard reads** are not forwarded by Windows ConPTY. Use OSC 52 for writes or the Kitty Clipboard Protocol (`OSC 5522`) where supported.

- **`win32-input-mode` (`CSI ? 9001 h`):** Not wired in the Win32 runtime yet; Anitty sends standard VT and Kitty keyboard sequences instead.
- **Remote SSH terminfo:** Local Windows shells use `TERM=xterm-256color`. For remote Linux and macOS hosts, use `anitty +ssh user@host` (or `shell-integration-features = ssh-env,ssh-terminfo`) so remote apps receive the full `xterm-ghostty` terminfo entry.

For the full upstream VT protocol specification, see the [Ghostty VT Reference](https://ghostty.org/docs/vt).
