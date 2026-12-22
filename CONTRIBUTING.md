# Contributing to Anitty

Thanks for wanting to help improve Anitty, the unofficial native Win32 fork of [Ghostty](https://github.com/ghostty-org/ghostty). Issues, discussions, bug reports, docs updates, and pull requests are all welcome.

## The Main Rule

> [!IMPORTANT]
> **You must understand your own code and be able to answer questions about your pull request.**

Using AI tools to write, debug, or explore code is completely fine. You do not need to jump through a vouch process or avoid AI assistants. However, you are responsible for what you submit:

- Know what your changes actually do and why they are needed.
- Be able to answer questions about your code, design choices, and edge cases during review.
- Test your changes before opening a pull request.

Pull requests that look like unreviewed AI output where the author cannot explain how the code works will be closed. See [AI_POLICY.md](AI_POLICY.md) for the short version.

## Where to Go

| What you want to do | Where to start |
| --- | --- |
| Report a bug | Open an [Issue](https://github.com/RecursiveFunctions/anitty/issues) (search open and closed issues first) |
| Suggest a feature or ask a question | Start a [Discussion](https://github.com/RecursiveFunctions/anitty/discussions) or open an [Issue](https://github.com/RecursiveFunctions/anitty/issues) |
| Fix a bug or add a feature | Open a [Pull Request](https://github.com/RecursiveFunctions/anitty/pulls) targeting the `windows` branch |
| Report an upstream Ghostty bug (non-Windows) | File it upstream at [ghostty-org/ghostty](https://github.com/ghostty-org/ghostty) |

## Development Workflow

Anitty tracks upstream Ghostty on the `windows` branch. Keeping Windows-specific work isolated makes upstream merges much easier.

### Where Things Live

| Area | Path |
| --- | --- |
| Win32 runtime and UI | `src/apprt/win32/` |
| Packaging and installer | `dist/windows/` (`make-zip.ps1`, `installer/anitty.iss`) |
| Feature documentation | `docs/` (auto-synced to the GitHub Wiki) |
| User notes and known issues | `dist/windows/README-windows.md` |
| Release history | `CHANGELOG.md` |

Prefer keeping Anitty-specific features in `src/apprt/win32/` rather than modifying shared upstream files (`src/terminal/`, `src/input/`, `include/ghostty.h`) unless the fix genuinely belongs there.

### Building and Testing on Windows

See [README.md](README.md#building) and [HACKING.md](HACKING.md) for toolchain setup (Zig matching `minimum_zig_version` in `build.zig.zon` and Visual Studio 2022 Build Tools).

```powershell
# Debug build
zig build -Dapp-runtime=win32

# Run Win32 unit tests
zig build test -Dapp-runtime=win32 -Dtest-filter=win32

# Format Zig code
zig fmt .
```

## Pull Request Checklist

Before opening a PR against `windows`:

1. Run `zig fmt .` and verify `zig build -Dapp-runtime=win32` and `zig build test -Dapp-runtime=win32 -Dtest-filter=win32` pass.
2. Add a user-facing bullet under `## [Unreleased]` in `CHANGELOG.md` (enforced by CI for code changes; release CI automatically stamps the version and updates `README.md` Recent Changes on publish), and update `README.md`, `docs/`, or `dist/windows/README-windows.md` if your change affects user-facing behavior, config options, keybindings, or CLI actions.
3. Keep the PR description concise and explain what changed, why, and how you tested it.
4. Be ready to discuss your implementation if questions come up during review.

> [!NOTE]
> For larger features or architectural changes, opening a Discussion or Issue first can save you time so we can align on the approach before you write a lot of code.
