# Shells, SSH, and CLI

## Shell Auto-Detection

When `command` is not set in `config.ghostty`, Anitty launches the first available shell in this order:

1. `pwsh.exe` (PowerShell 7) on `PATH`
2. Windows PowerShell 5.1 (`%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe`)
3. `cmd.exe` (`%COMSPEC%`)

To run another shell (such as MSYS2 Fish, Git Bash, or WSL), use forward slashes or the `direct:` prefix because backslashes act as escape characters in `command`:

```ini
command = C:/msys64/usr/bin/fish.exe -l
# or
command = wsl.exe ~ -d Ubuntu
```

## Automatic Shell Integration

Anitty automatically injects shell integration for PowerShell 7, Windows PowerShell 5.1, and `cmd.exe`.

| Shell | Integrated Features |
| --- | --- |
| PowerShell 7 / 5.1 | Prompt marks (`jump_to_prompt`), command exit codes, smart close confirmation, OSC 7 working directory reporting (new tabs/splits inherit CWD), and dynamic titles |
| `cmd.exe` | Prompt marks |

Set `shell-integration = none` in your config to disable automatic injection.

## Remote SSH and `xterm-ghostty` Terminfo

Local Windows shells receive `TERM=xterm-256color`. For remote Linux/macOS hosts, use either:

- `anitty +ssh user@host`, or
- `shell-integration-features = ssh-env,ssh-terminfo` in `config.ghostty`.

Anitty compiles and caches the `xterm-ghostty` terminfo entry on the remote host automatically (manage cached hosts with `anitty +ssh-cache`).

## CLI `+actions` Reference

Anitty is a GUI executable that automatically attaches to the launching console when invoked with a `+action` flag.

| Command | Description |
| --- | --- |
| `anitty +version` (`--version`) | Print version and build metadata |
| `anitty +help` (`--help`, `-h`) | Print CLI or option help |
| `anitty +show-config` | Dump active config (add `--default --docs` for all options) |
| `anitty +validate-config` | Validate config syntax and exit non-zero on errors |
| `anitty +explain-config` | Explain a specific config option |
| `anitty +edit-config` | Open the config file in your terminal editor |
| `anitty +list-fonts` | List font families discovered from system and per-user font folders |
| `anitty +show-face` | Show which font face renders a given codepoint |
| `anitty +list-themes` | Preview and list bundled color themes |
| `anitty +list-colors` | List named RGB colors |
| `anitty +list-keybinds` | List active or `--default` keybindings |
| `anitty +list-actions` | List all supported keybind actions |
| `anitty +ssh` | SSH wrapper with automatic `xterm-ghostty` terminfo setup |
| `anitty +ssh-cache` | Inspect or clear the remote SSH terminfo cache |
| `anitty +crash-report` | List local crash minidumps |
| `anitty +new-window` | Ask the running Anitty instance to open a new window via IPC |
| `anitty +new-tab` | Ask the running Anitty instance to open a new tab via IPC |
| `anitty +toggle-quick-terminal` | Toggle the drop-down quick terminal via IPC (`--class`, `--help`) |

> [!NOTE]
> Windows UIPI blocks `WM_COPYDATA` IPC between elevated (Administrator) and non-elevated processes. Run `+new-window`, `+new-tab`, and `+toggle-quick-terminal` at the same elevation level as the target Anitty window.
