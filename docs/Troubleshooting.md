# Troubleshooting and Known Issues

## Common Issues

| Symptom | Cause and Fix |
| --- | --- |
| **Windows SmartScreen warns on install or launch** | Builds produced without a public CA certificate trigger SmartScreen. Verify the download against `SHA256SUMS.txt` on the release page, then choose **More info** -> **Run anyway**. |
| **Anitty exits at startup or shows no window** | Capture stderr logs (below) and check for OpenGL errors. Anitty requires OpenGL 4.3. Update your GPU driver, or on VMs/RDP verify `bin\mesa\` is present and test `ANITTY_OPENGL_DRIVER=mesa`. |
| **Themes or shell integration are missing** | The `share\` folder is not adjacent to `bin\`. Keep the portable zip layout intact or set `GHOSTTY_RESOURCES_DIR` to your `share\ghostty` folder. Run `anitty +list-themes` to verify. |
| **A font is not found** | Run `anitty +list-fonts` to see every family Anitty discovered from `C:\Windows\Fonts` and `%LOCALAPPDATA%\Microsoft\Windows\Fonts`. Legacy `.fon` bitmap fonts are not supported. |
| **`+new-tab`, `+new-window`, or `+toggle-quick-terminal` does nothing** | IPC targets a running Anitty instance with the same `class` and the same elevation level. Windows UIPI blocks messages between Administrator and standard user processes. |
| **Ctrl+C does not interrupt commands** | Anitty inherited `IGNORE_CTRL_C` from the parent process that launched it. Start Anitty from the Start menu, Explorer, or a normal shell. |
| **Resizing garbles prompts or drops top lines** | Bundled `conpty.dll` and `OpenConsole.exe` are missing from `bin\`, causing fallback to inbox `conhost.exe`. Re-extract the release package or run `make-zip.ps1`. |

## Capturing Logs

Anitty is a GUI executable, so redirect stderr to capture logs:

```powershell
# PowerShell
Start-Process anitty.exe -RedirectStandardError "$env:TEMP\anitty.log"
```

```cmd
:: cmd.exe
anitty.exe 2> %TEMP%\anitty.log
```

Release builds log at `info` level and above. Set `GHOSTTY_LOG=false` to disable logging or `GHOSTTY_LOG=stderr` to force stderr output.

## Crash Minidumps

When Anitty crashes, it writes a local `.dmp` minidump (and a `.txt` panic file for Zig panics) to `%LOCALAPPDATA%\ghostty\crash` (or `%XDG_STATE_HOME%\ghostty\crash`). Nothing is uploaded automatically.

```powershell
anitty +crash-report
```

> [!WARNING]
> A minidump contains thread stacks and referenced memory, which can include terminal contents or sensitive data. Review before attaching a `.dmp` to a public issue.

## Platform Limitations and Known Issues

- **OSC 52 clipboard reads:** Windows ConPTY does not forward OSC 52 read queries to the terminal. OSC 52 clipboard writes work.
- **`win32-input-mode` (`CSI ? 9001 h`):** Not wired in the Win32 apprt yet; Anitty sends standard VT / Kitty keyboard sequences instead.
- **Secure Input:** `toggle_secure_input` / `auto-secure-input` excludes the window from screen capture via `SetWindowDisplayAffinity(WDA_EXCLUDEFROMCAPTURE)` and shows a lock icon, but non-`uiAccess` Win32 apps cannot block same-integrity `WH_KEYBOARD_LL` hooks.
- **Windows 11 Explorer context menu:** **Open Anitty here** appears under **Show more options** because Windows 11 restricts top-level menu entries to packaged MSIX apps.
- **CJK IME:** Preedit, commit, and candidate window positioning are implemented and unit-tested, but still need more live JA/ZH/KO IME testing. Bug reports are welcome.
- **Distribution:** Only `x86_64` builds are published today; ARM64 builds and a `winget` package are not yet available.
