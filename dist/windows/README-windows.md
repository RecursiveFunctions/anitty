# Anitty for Windows

Anitty is an unofficial native Win32 terminal emulator (`-Dapp-runtime=win32`)
forked from [Ghostty](https://github.com/ghostty-org/ghostty) that renders with
OpenGL and runs shells through ConPTY. It is experimental: the features below
work, but see [Known issues](#known-issues) before relying on it.

## Requirements

- Windows 11 (x86_64). Windows 10 (1809+) is supported via the bundled ConPTY runtime.
- A GPU and driver that provide **OpenGL 4.3** (any current NVIDIA, AMD, or
  Intel driver). On GPU-less virtual machines, Azure Virtual Desktop, and
  Remote Desktop sessions without a hardware OpenGL 4.3 driver, release builds
  automatically fall back to the bundled Mesa3D runtime in `bin\mesa\`
  (using DirectX 12 / Microsoft WARP or LLVMpipe) without affecting hardware
  GPU systems.

## Portable zip

Extract `Anitty-Windows-x64-avx2.zip` (recommended for 2013+ AVX2 CPUs) or
`Anitty-Windows-x64.zip` anywhere and run `anitty\bin\anitty.exe` (local
`make-zip.ps1` builds name the archive `anitty-<version>-windows-x86_64.zip`).
Keep the folder layout intact: Anitty finds its themes, shell integration and
terminfo by walking up from `bin\` to `share\ghostty` (it looks for
`share\terminfo\ghostty.terminfo`). Setting `GHOSTTY_RESOURCES_DIR` overrides
the lookup.

```
anitty\
  bin\anitty.exe
  share\ghostty\themes\...
  share\ghostty\shell-integration\...
  share\locale\...\LC_MESSAGES\com.mitchellh.ghostty.mo
  share\terminfo\ghostty.terminfo
  LICENSE
  README-windows.md
```

The portable build does not create a Start menu shortcut, so some taskbar
pinning behaviour only works with the installer.

### "Open Anitty here" without the installer

The installer adds the context menu entry for you. For the portable build,
run this in PowerShell (no elevation needed), with `$exe` pointing at your
copy of `anitty.exe`:

```powershell
$exe = "C:\Tools\anitty\bin\anitty.exe"
foreach ($key in "Directory\shell", "Directory\Background\shell", "Drive\shell") {
    $k = "HKCU:\Software\Classes\$key\Anitty"
    New-Item -Path "$k\command" -Force | Out-Null
    Set-ItemProperty -Path $k -Name "(default)" -Value "Open Anitty here"
    Set-ItemProperty -Path $k -Name Icon -Value "`"$exe`",0"
    Set-ItemProperty -Path "$k\command" -Name "(default)" -Value "`"$exe`" `"--working-directory=%V\.`""
}
```

The trailing `\.` keeps drive roots such as `C:\` from escaping the closing
quote. To remove the entries:

```powershell
foreach ($key in "Directory\shell", "Directory\Background\shell", "Drive\shell") {
    Remove-Item "HKCU:\Software\Classes\$key\Anitty" -Recurse
}
```

## Installer

`Anitty-Windows-Setup-x64-avx2.exe` (or `Anitty-Windows-Setup-x64.exe`, named
`anitty-<version>-windows-x86_64-setup.exe` for local `ISCC.exe` builds)
installs per user into `%LOCALAPPDATA%\Programs\Anitty` without UAC. It creates
a Start menu shortcut carrying the AppUserModelID `dev.recursivefunctions.anitty`
and, unless the task is unticked, an "Open Anitty here" entry on the folder,
folder background and drive context menus. An all-users install into
`Program Files` is available from the elevation dialog or with `/ALLUSERS`.

Silent install and uninstall:

```
Anitty-Windows-Setup-x64-avx2.exe /VERYSILENT /CURRENTUSER [/DIR="C:\path"] [/TASKS="contextmenu"]
"%LOCALAPPDATA%\Programs\Anitty\unins000.exe" /VERYSILENT
```

Uninstalling removes the program files, shortcuts, context menu keys and
the uninstall entry. It leaves your configuration
(`%LOCALAPPDATA%\ghostty`, `%APPDATA%\ghostty`) in place.

Windows 11 shows "Open Anitty here" under "Show more options"; the
top-level Windows 11 menu requires a packaged (MSIX) app.

## Configuration

The configuration file is `%APPDATA%\ghostty\config.ghostty`. Anitty
creates it with a commented template on first run. A file named `config`
in the same folder is also read. `XDG_CONFIG_HOME`, if set, takes
precedence over `%APPDATA%`. Older builds used `%LOCALAPPDATA%\ghostty`;
files there are still read when nothing exists in `%APPDATA%\ghostty`.

`ctrl+,` opens the file (with the `.ghostty` file association if there is
one, otherwise `%VISUAL%`, `%EDITOR%` or Notepad) and `ctrl+shift+,`
reloads it. Errors are shown in a dialog at startup and on reload.
`anitty +validate-config` checks the file from a console, and
`anitty +show-config --default --docs` prints every option with its
documentation.

All options are documented on the
[Ghostty website](https://ghostty.org/docs/config). Options that only
apply to macOS or GTK are ignored.

## Shells

Without a `command` setting Anitty starts the first of:

1. `pwsh.exe` (PowerShell 7) if it is on `PATH`,
2. Windows PowerShell 5.1
   (`%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe`),
3. `cmd.exe` (`%COMSPEC%`).

To use something else set `command`, for example `command = cmd.exe`. The
value is split on whitespace and backslashes act as escape characters, so
write paths with forward slashes (`command = C:/msys64/usr/bin/fish.exe -l`)
or use the `direct:` prefix.

Shells see `TERM=xterm-256color` locally. When connecting to remote hosts via
`anitty +ssh` (or via `ssh` in PowerShell, Bash, Zsh, Fish, Elvish, or Nushell
with `shell-integration-features = ssh-env,ssh-terminfo`), Anitty automatically
compiles and caches the `xterm-ghostty` terminfo entry on the remote machine.

Shell integration is injected automatically for PowerShell 7, Windows
PowerShell 5.1 and `cmd.exe`. PowerShell gets prompt marks, exit codes,
working directory reporting (new tabs and splits open in the same folder)
and titles; `cmd.exe` gets prompt marks only. See
`src/shell-integration/README.md` in the Anitty source for details and for
loading it manually. Set `shell-integration = none` to turn it off.

## Keybindings

The defaults match Ghostty on Linux (except fullscreen, which uses `f11`). The most used ones:

| Keys                            | Action                |
| ------------------------------- | --------------------- |
| `ctrl+shift+c` / `ctrl+ins`     | Copy                  |
| `ctrl+shift+v`                  | Paste                 |
| `shift+ins` / middle-click      | Paste selection       |
| `ctrl+shift+t`                  | New tab               |
| `ctrl+shift+n`                  | New window            |
| `ctrl+shift+w`                  | Close tab             |
| `alt+1` ... `alt+8`, `alt+9`    | Go to tab N, last tab |
| `ctrl+tab`, `ctrl+pgdn`         | Next tab              |
| `ctrl+shift+o` / `ctrl+shift+e` | Split right / down    |
| `ctrl+alt+arrow`                | Move between splits   |
| `f11`                           | Toggle fullscreen     |
| `ctrl+shift+q`                  | Quit                  |

`anitty +list-keybinds --default` prints the full list.

## Logs

Anitty is a GUI program, so it has no console of its own. To capture its
log, start it with standard error redirected to a file. From PowerShell:

```powershell
Start-Process anitty.exe -RedirectStandardError "$env:TEMP\anitty.log"
```

From `cmd.exe`:

```
anitty.exe 2> %TEMP%\anitty.log
```

Release builds log at `info` level and above; debug builds also log
`debug` messages and attach to the console they were started from.
`GHOSTTY_LOG=false` disables logging and `GHOSTTY_LOG=stderr` turns it back
on (see "Logging" in `HACKING.md`).

## Crash reports

When Anitty crashes it writes a minidump (`.dmp`) to
`%LOCALAPPDATA%\ghostty\crash` (or `%XDG_STATE_HOME%\ghostty\crash` when
`XDG_STATE_HOME` is set). A Zig panic also writes a `.txt` file with the
panic message next to the dump. Nothing is sent anywhere.

List the reports from a console:

```
anitty +crash-report
```

When reporting a crash, attach the `.dmp` (and `.txt`, if present) and
say which build you ran. Dumps are symbolised with the `anitty.pdb` from
the same build, so keep it if you build Anitty yourself.

> [!WARNING]
>
> A minidump contains the stack of every thread at the time of the crash
> and the memory those stacks point to, which can include terminal contents
> or other sensitive data. Review before sharing it publicly.

## Troubleshooting

- SmartScreen warns about the installer or `anitty.exe`. If a build was
  produced without a public CA certificate attached (see
  [Code signing policy](#code-signing-policy)),
  choose "More info", then "Run anyway".
- Anitty exits at start or shows no window. Capture a log (see
  [Logs](#logs)) and look for OpenGL errors. Anitty needs OpenGL 4.3; update
  the GPU driver, or see the remote desktop entry under
  [Known issues](#known-issues).
- Themes or shell integration are missing. The `share` folder is not
  where Anitty expects it. Keep the zip layout intact or set
  `GHOSTTY_RESOURCES_DIR` to the `share\ghostty` folder.
  `anitty +list-themes` is a quick check.
- A font is not found. `anitty +list-fonts` lists the families
  Anitty sees, from both the system and the per-user font folders.
- `anitty +new-tab` or `+new-window` does nothing or opens a separate
  instance. The command talks to a running Anitty with the same `class`.
  It cannot reach an Anitty running elevated ("as administrator") from a
  non-elevated console, and the reverse.
- Ctrl+C does not interrupt programs. This happens when Anitty itself
  was started by a process that ignores Ctrl+C; the setting is inherited
  by the shell. Start Anitty from the Start menu, Explorer or a normal
  shell.

## Known issues

Platform limitations:

- Remote desktop and virtual machines. Release packages bundle Mesa3D
  (`opengl32.dll`, `libgallium_wgl.dll`, `dxil.dll`) in `bin\mesa\`. At startup
  Anitty probes the system OpenGL driver first so desktop/laptop GPUs use
  native hardware OpenGL; if the system only exposes GDI Generic OpenGL 1.1 or
  lacks OpenGL 4.3 Core, Anitty automatically loads `bin\mesa\opengl32.dll`
  (rendering via D3D12/WARP or LLVMpipe). Set `ANITTY_OPENGL_DRIVER=mesa` or
  `ANITTY_OPENGL_DRIVER=system` to override auto-detection, or
  `GHOSTTY_WIN32_PRESENTER=d3d11|warp` to select the optional DXGI swapchain
  presenter (`src/renderer/opengl/d3d11_presenter.zig`). When building from
  source without `make-zip.ps1`, copy Mesa3D into `bin\mesa\` or install the
  Microsoft OpenCL/OpenGL Compatibility Pack on GPU-less VMs.
- OSC 52 clipboard read does not work because ConPTY does not forward the
  query to the terminal. OSC 52 clipboard writes work.
- `copy-on-select = primary` copies selections to the internal Win32
  selection buffer (pasted with `shift+ins` or middle-click); set
  `copy-on-select = clipboard` to also copy selections to the Windows
  system clipboard (`CF_UNICODETEXT` + `CF_HTML`).
- `win32-input-mode` (`CSI ? 9001 h`), which ConPTY requests at startup,
  is not supported. Input is sent as VT sequences instead.
- Elevated and non-elevated instances cannot talk to each other
  (`+new-tab`, `+new-window`), because Windows blocks the message from a
  lower integrity level.
- Secure Input (`toggle_secure_input` / `auto-secure-input`) excludes the
  Anitty window from screen capture and recording via
  `SetWindowDisplayAffinity(WDA_EXCLUDEFROMCAPTURE)` and displays a lock
  indicator, though user-mode Win32 processes cannot block same-integrity-level
  `WH_KEYBOARD_LL` hooks without `uiAccess="true"`.
- The "Open Anitty here" entry only appears under "Show more options".
- Resizing without the bundled ConPTY (`conpty.dll` and `OpenConsole.exe`
  missing from the `bin` folder) loses lines at the top and can garble the
  prompt, because the inbox console host repaints the screen after every
  resize. See [Bundled ConPTY](#bundled-conpty) below.

Not implemented yet:

- IME (Japanese, Chinese, Korean input) is implemented, including the
  candidate window at the cursor, but not yet verified with a real IME.
  Reports are welcome.
- Color emoji use the bundled Noto Color Emoji font. Segoe UI Emoji
  (COLR color font) is found but renders in grayscale if selected.
- OSC 8 links open only `http`, `https`, `mailto` and local `file`
  URLs (folders and non-executable files); other schemes are refused.
- `.fon` bitmap fonts are not listed.
- No winget package yet. Only x86_64 builds are produced.

## Building a release

Requirements: Zig (see `build.zig.zon`), PowerShell 5.1+ and, for the
installer, Inno Setup 6
(`winget install --id JRSoftware.InnoSetup -e`). Setting up the Zig and
MSVC toolchain on Windows is described under "Windows" in `HACKING.md`.

```
zig build -Dapp-runtime=win32 -Doptimize=ReleaseFast -Dcpu=baseline -Dversion-string=1.2.3 -p build\release
zig build -Dapp-runtime=win32 -Doptimize=ReleaseFast -Dcpu=x86_64_v3 -Dversion-string=1.2.3 -p build\release-avx2
pwsh -File dist\windows\make-zip.ps1 -Prefix build\release -OutDir build\dist
pwsh -File dist\windows\make-zip.ps1 -Prefix build\release-avx2 -OutDir build\dist -Variant avx2
ISCC.exe /DAppVersion=1.2.3 /DSourceDir=build\dist\staging\anitty /DOutputDir=build\dist dist\windows\installer\anitty.iss
ISCC.exe /DAppVersion=1.2.3 /DVariant=avx2 /DSourceDir=build\dist\staging-avx2\anitty /DOutputDir=build\dist dist\windows\installer\anitty.iss
```

`-Doptimize=ReleaseFast` strips the executable by default. `make-zip.ps1`
reads the version from `anitty.exe +version` unless `-Version` is given,
and writes entries in sorted order with a fixed timestamp so the same
inputs produce the same zip with the same PowerShell edition
(5.1 and 7 use different deflate implementations). The unpacked tree is
left in `<OutDir>\staging\anitty` for the installer. `ISCC.exe` is not
long-path aware, so keep `OutDir` short enough that
`staging\anitty\share\...` stays under 260 characters.

### Bundled ConPTY

Releases should ship `conpty.dll` and `OpenConsole.exe` from Microsoft's
MIT-licensed [`Microsoft.Windows.Console.ConPTY`](https://www.nuget.org/packages/Microsoft.Windows.Console.ConPTY)
NuGet package next to `anitty.exe`. When they are present Anitty uses
them instead of the ConPTY built into Windows; without them it falls back
to the inbox `conhost.exe`, which repaints the whole screen after every
resize and garbles reflowed output and multi-line prompts. They are not
checked into the repository. `make-zip.ps1` downloads the pinned package
version by default (checked against a pinned SHA-256). Use
`-ConptyVersion <v>` to pick another version, `-ConptyDir <dir>` to take
both files from a local folder, or `-NoConpty` to leave them out. Output
goes to `dist\windows\out\` (git-ignored) unless `-OutDir` is given:

```
pwsh -File dist\windows\make-zip.ps1 -Prefix build\release
```

The pinned default is `1.25.260710002-preview`: 1.25 is the first version
that resynchronises the cursor after a resize, and it is still a preview
on NuGet. Move the default to the first stable 1.25 release when one
ships.

The installer packages whatever `bin\` holds in the staged tree. Version
1.25 or newer is needed for correct resizing: older versions do not
resynchronise the cursor with the terminal after a resize. For a dev
build, copy the two files into `zig-out\bin`.

### Bundled Mesa3D fallback

On `x86_64`, `make-zip.ps1` also downloads a pinned, SHA-256-verified build of
Mesa3D (`pal1000/mesa-dist-win`) and stages `opengl32.dll`,
`libgallium_wgl.dll`, and `dxil.dll` into `bin\mesa\`. Keeping Mesa3D in
`bin\mesa\` instead of `bin\` ensures hardware NVIDIA/AMD/Intel drivers are
still preferred on desktop systems while GPU-less VMs and RDP sessions
automatically fall back to Mesa3D on first launch. Use `-MesaVersion <v>` to
select another release, `-MesaDir <dir>` to use local DLLs, or `-NoMesa` to
omit the fallback from a local dev package.

## Updating

Open the Command Palette (`ctrl+shift+p`) and run **Check for Updates**. When a newer GitHub release is available, Anitty downloads `SHA256SUMS.txt` and the matching asset (`Anitty-Windows-Setup-x64-avx2.exe` / `Anitty-Windows-Setup-x64.exe` for installer setups, `Anitty-Windows-x64-avx2.zip` / `Anitty-Windows-x64.zip` for portable setups, automatically selecting `-avx2` on AVX2-capable CPUs), verifies the SHA-256 checksum, and installs the update in place.

## Code signing policy

Free code signing provided by [SignPath.io](https://signpath.io/), certificate by [SignPath Foundation](https://signpath.org/).

- Committers and reviewers: [`@RecursiveFunctions`](https://github.com/RecursiveFunctions)
- Approvers: [`@RecursiveFunctions`](https://github.com/RecursiveFunctions)
- Privacy policy: This program will not transfer any information to other networked systems unless specifically requested by the user or the person installing or operating it.

## Credits

- Upstream terminal core: [`ghostty-org/ghostty`](https://github.com/ghostty-org/ghostty) by Mitchell Hashimoto and contributors.
- Initial Win32 runtime (`src/apprt/win32/`), WGL setup, and packaging scripts: [`phalladar/ghostty-windows`](https://github.com/phalladar/ghostty-windows) by Josh Auriemma.
