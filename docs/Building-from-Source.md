# Building from Source

## Prerequisites

| Requirement | Details |
| --- | --- |
| **Zig** | Version matching `minimum_zig_version` in `build.zig.zon` (currently `0.17.0+`): `winget install --id zig.zig --exact --version 0.17.0` |
| **MSVC Toolchain** | Visual Studio 2022 Build Tools with the **Desktop development with C++** workload and a Windows 10/11 SDK (Zig discovers it automatically; no Developer Command Prompt needed) |
| **PowerShell** | PowerShell 5.1+ or PowerShell 7 (`pwsh`) for packaging scripts |
| **Inno Setup 6** | Optional, only needed to build the `.exe` installer: `winget install --id JRSoftware.InnoSetup -e` |

> [!TIP]
> Enable Windows **Developer Mode** (for symlinks inside dependency tarballs) and run `git config --global core.longpaths true` before cloning and fetching Zig dependencies.

## Debug Build and Unit Tests

```powershell
git clone -b windows https://github.com/RecursiveFunctions/anitty.git
cd anitty

# Debug build (outputs zig-out\bin\anitty.exe)
zig build -Dapp-runtime=win32

# Build and launch immediately
zig build run -Dapp-runtime=win32

# Run Win32 unit tests
zig build test -Dapp-runtime=win32 -Dtest-filter=win32
```

Without the MSVC toolset, you can build against Zig's bundled mingw-w64 headers by passing `-Dtarget=x86_64-windows-gnu`.

## Release Packaging (Portable Zip and Installer)

Release builds produce both a baseline `x86_64` build and an AVX2 (`x86_64_v3`) build, bundle pinned SHA-256-verified ConPTY and Mesa3D DLLs, and wrap the staged tree with Inno Setup:

```powershell
# 1. Build baseline and AVX2 release binaries
zig build -Dapp-runtime=win32 -Doptimize=ReleaseFast -Dcpu=baseline -Dversion-string=1.4.1 -p build\release
zig build -Dapp-runtime=win32 -Doptimize=ReleaseFast -Dcpu=x86_64_v3 -Dversion-string=1.4.1 -p build\release-avx2

# 2. Stage bundled ConPTY + Mesa3D and create portable zips
pwsh -File dist\windows\make-zip.ps1 -Prefix build\release -OutDir build\dist
pwsh -File dist\windows\make-zip.ps1 -Prefix build\release-avx2 -OutDir build\dist -Variant avx2

# 3. Build Inno Setup installers
ISCC.exe /DAppVersion=1.4.1 /DSourceDir=build\dist\staging\anitty /DOutputDir=build\dist dist\windows\installer\anitty.iss
ISCC.exe /DAppVersion=1.4.1 /DVariant=avx2 /DSourceDir=build\dist\staging-avx2\anitty /DOutputDir=build\dist dist\windows\installer\anitty.iss
```

### `make-zip.ps1` Flags

| Flag | Purpose |
| --- | --- |
| `-ConptyVersion <v>` / `-ConptyDir <dir>` / `-NoConpty` | Override or omit bundled `conpty.dll` + `OpenConsole.exe` |
| `-MesaVersion <v>` / `-MesaDir <dir>` / `-NoMesa` | Override or omit bundled `bin\mesa\` Mesa3D fallback DLLs |
| `-Variant avx2` | Tag archive and staging directory for AVX2 builds |

> [!NOTE]
> `ISCC.exe` is not long-path aware. Keep `-OutDir` short (such as `build\dist`) so `staging\anitty\share\...` stays under 260 characters.
