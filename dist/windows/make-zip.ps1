[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Prefix,

    [string]$Version,

    [string]$OutDir = (Join-Path $PSScriptRoot "out"),

    [string]$Arch = "x86_64",

    [string]$Variant = "",

    [switch]$NoConpty,

    [string]$ConptyVersion = "1.25.260710002-preview",

    [string]$ConptyDir,

    [switch]$NoMesa,

    [string]$MesaVersion = "26.3.1",

    [string]$MesaDir
)

$ErrorActionPreference = "Stop"

$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..")
$Prefix = (Resolve-Path $Prefix).Path
$exe = Join-Path $Prefix "bin\anitty.exe"

$themesDir = Join-Path $Prefix "share\ghostty\themes"
if (-not (Test-Path $themesDir)) {
    $zon = Get-Content (Join-Path $repoRoot "build.zig.zon") -Raw
    if ($zon -notmatch '\.iterm2_themes\s*=\s*\.\{[^}]*\.url\s*=\s*"([^"]+)"') {
        throw "could not find the iTerm2 themes URL in build.zig.zon"
    }
    $themesUrl = $Matches[1]
    $themesTgz = Join-Path $env:TEMP "ghostty-themes.tgz"
    Write-Output "fetching themes: $themesUrl"
    Invoke-WebRequest -UseBasicParsing -OutFile $themesTgz $themesUrl
    New-Item -ItemType Directory -Force $themesDir | Out-Null
    tar -xzf $themesTgz -C $themesDir --strip-components=2
    if ($LASTEXITCODE -ne 0) { throw "could not extract $themesTgz" }

    # Windows does not permit colons in file names. Keep all themes by
    # changing only that character after tar writes the POSIX names.
    Get-ChildItem $themesDir -File | ForEach-Object {
        $safeName = $_.Name -replace '[:<>"/\\|?*]', ' -'
        if ($safeName -ne $_.Name) {
            Rename-Item -LiteralPath $_.FullName -NewName $safeName
        }
    }
}

$required = @(
    $exe,
    (Join-Path $Prefix "share\ghostty\themes"),
    (Join-Path $Prefix "share\ghostty\shell-integration"),
    (Join-Path $Prefix "share\locale"),
    (Join-Path $Prefix "share\terminfo\ghostty.terminfo")
)
foreach ($path in $required) {
    if (-not (Test-Path $path)) {
        throw "missing $path; build with: zig build -Dapp-runtime=win32 -Doptimize=ReleaseFast -p `"$Prefix`""
    }
}

if (-not $Version) {
    $line = & $exe +version 2>$null | Select-String -Pattern "^\s*-?\s*version:\s*(\S+)" | Select-Object -First 1
    if (-not $line) { throw "could not read version from '$exe +version'; pass -Version" }
    $Version = $line.Matches[0].Groups[1].Value
}

New-Item -ItemType Directory -Force $OutDir | Out-Null
$OutDir = (Resolve-Path $OutDir).Path
$variantSuffix = if ([string]::IsNullOrWhiteSpace($Variant)) { "" } else { "-$Variant" }
$name = "anitty-$Version-windows-$Arch$variantSuffix"
$staging = Join-Path $OutDir "staging$variantSuffix"
$root = Join-Path $staging "anitty"

if (Test-Path $staging) { Remove-Item -Recurse -Force $staging }
New-Item -ItemType Directory -Force (Join-Path $root "bin") | Out-Null
New-Item -ItemType Directory -Force (Join-Path $root "share") | Out-Null

Copy-Item $exe (Join-Path $root "bin")

if (-not $NoConpty -and -not $ConptyDir) {
    $pinned = @{ "1.25.260710002-preview" = "86edb1054c6f56d7377117ff75489197a5f095fe9835df3ad04c2ba9d826b114" }
    $id = "microsoft.windows.console.conpty"
    $cache = Join-Path $OutDir "conpty-$ConptyVersion"
    $nupkg = Join-Path $OutDir "$id.$ConptyVersion.nupkg"
    if (-not (Test-Path $nupkg)) {
        Invoke-WebRequest -UseBasicParsing -OutFile $nupkg "https://api.nuget.org/v3-flatcontainer/$id/$ConptyVersion/$id.$ConptyVersion.nupkg"
    }
    $hash = (Get-FileHash -Algorithm SHA256 $nupkg).Hash.ToLowerInvariant()
    if ($pinned.ContainsKey($ConptyVersion) -and $pinned[$ConptyVersion] -ne $hash) {
        Remove-Item -Force $nupkg
        throw "SHA256 mismatch for $nupkg ($hash)"
    }
    if (Test-Path $cache) { Remove-Item -Recurse -Force $cache }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::ExtractToDirectory($nupkg, $cache)
    $nativeArch = switch ($Arch) { "x86_64" { "x64" } "aarch64" { "arm64" } default { throw "no ConPTY package mapping for arch $Arch" } }
    $ConptyDir = Join-Path $OutDir "conpty-$ConptyVersion-$nativeArch"
    New-Item -ItemType Directory -Force $ConptyDir | Out-Null
    Copy-Item (Join-Path $cache "runtimes\win-$nativeArch\native\conpty.dll") $ConptyDir
    Copy-Item (Join-Path $cache "build\native\runtimes\$nativeArch\OpenConsole.exe") $ConptyDir
    Write-Output "conpty: $id $ConptyVersion sha256=$hash"
}
if ($ConptyDir) {
    foreach ($f in @("conpty.dll", "OpenConsole.exe")) {
        $src = Join-Path $ConptyDir $f
        if (-not (Test-Path $src)) { throw "missing $src" }
        Copy-Item $src (Join-Path $root "bin")
    }
}

if (-not $NoMesa -and -not $MesaDir -and $Arch -eq "x86_64") {
    $pinnedMesa = @{ "26.3.1" = "64e84cf13d67dd354640bf443ed0445e6a83afd06a5729f0750b3744d633b3f1" }
    $mesaArchive = Join-Path $OutDir "mesa3d-$MesaVersion-release-msvc.7z"
    $mesaCache = Join-Path $OutDir "mesa-$MesaVersion-x64"
    if (-not (Test-Path $mesaArchive)) {
        $mesaUrl = "https://github.com/pal1000/mesa-dist-win/releases/download/$MesaVersion/mesa3d-$MesaVersion-release-msvc.7z"
        Write-Output "fetching Mesa3D fallback: $mesaUrl"
        Invoke-WebRequest -UseBasicParsing -OutFile $mesaArchive $mesaUrl
    }
    $mesaHash = (Get-FileHash -Algorithm SHA256 $mesaArchive).Hash.ToLowerInvariant()
    if ($pinnedMesa.ContainsKey($MesaVersion) -and $pinnedMesa[$MesaVersion] -ne $mesaHash) {
        Remove-Item -Force $mesaArchive
        throw "SHA256 mismatch for $mesaArchive ($mesaHash)"
    }
    $mesaFiles = @("opengl32.dll", "libgallium_wgl.dll", "dxil.dll")
    $needExtract = $false
    foreach ($f in $mesaFiles) {
        if (-not (Test-Path (Join-Path $mesaCache $f))) { $needExtract = $true; break }
    }
    if ($needExtract) {
        $mesaTmp = Join-Path $OutDir "mesa-extract-$MesaVersion"
        if (Test-Path $mesaTmp) { Remove-Item -Recurse -Force $mesaTmp }
        New-Item -ItemType Directory -Force $mesaTmp | Out-Null
        $extracted = $false
        $tarExe = Get-Command tar.exe -ErrorAction SilentlyContinue
        if ($tarExe) {
            & $tarExe.Source -xf $mesaArchive -C $mesaTmp x64/opengl32.dll x64/libgallium_wgl.dll x64/dxil.dll
            if ($LASTEXITCODE -eq 0) { $extracted = $true }
        }
        if (-not $extracted) {
            $sevenZip = Get-Command 7z.exe -ErrorAction SilentlyContinue
            if (-not $sevenZip -and (Test-Path "C:\Program Files\7-Zip\7z.exe")) {
                $sevenZip = Get-Item "C:\Program Files\7-Zip\7z.exe"
            }
            if (-not $sevenZip) { throw "could not extract $mesaArchive; neither tar.exe nor 7z.exe succeeded" }
            & $sevenZip.FullName x -y "-o$mesaTmp" $mesaArchive x64/opengl32.dll x64/libgallium_wgl.dll x64/dxil.dll | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "7z failed to extract $mesaArchive" }
        }
        New-Item -ItemType Directory -Force $mesaCache | Out-Null
        foreach ($f in $mesaFiles) {
            Copy-Item (Join-Path $mesaTmp "x64\$f") $mesaCache -Force
        }
        Remove-Item -Recurse -Force $mesaTmp
    }
    $MesaDir = $mesaCache
    Write-Output "mesa: pal1000/mesa-dist-win $MesaVersion sha256=$mesaHash"
}
if ($MesaDir) {
    $mesaDest = New-Item -ItemType Directory -Force (Join-Path $root "bin\mesa")
    foreach ($f in @("opengl32.dll", "libgallium_wgl.dll", "dxil.dll")) {
        $src = Join-Path $MesaDir $f
        if (-not (Test-Path $src)) { throw "missing $src" }
        Copy-Item $src $mesaDest
    }
}

Copy-Item -Recurse (Join-Path $Prefix "share\ghostty") (Join-Path $root "share")
Copy-Item -Recurse (Join-Path $Prefix "share\locale") (Join-Path $root "share")
Copy-Item -Recurse (Join-Path $Prefix "share\terminfo") (Join-Path $root "share")
Copy-Item (Join-Path $repoRoot "LICENSE") $root
Copy-Item (Join-Path $PSScriptRoot "THIRD-PARTY-NOTICES.md") $root
$fontLicenses = New-Item -ItemType Directory -Force (Join-Path $root "licenses\fonts")
foreach ($f in @("README.md", "OFL.txt", "MIT.txt", "BSD-2-Clause.txt")) {
    Copy-Item (Join-Path $repoRoot "src\font\res\$f") $fontLicenses
}
Copy-Item (Join-Path $PSScriptRoot "README-windows.md") $root

$zip = Join-Path $OutDir "$name.zip"
if (Test-Path $zip) { Remove-Item -Force $zip }

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$epoch = [DateTimeOffset]::new(1980, 1, 1, 0, 0, 0, [TimeSpan]::Zero)
$files = Get-ChildItem -Recurse -File $staging | Sort-Object { $_.FullName.Substring($staging.Length + 1).Replace('\', '/') } -Culture ([Globalization.CultureInfo]::InvariantCulture)
$stream = [IO.File]::Open($zip, [IO.FileMode]::CreateNew)
try {
    $archive = [IO.Compression.ZipArchive]::new($stream, [IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($file in $files) {
            $entryName = $file.FullName.Substring($staging.Length + 1).Replace('\', '/')
            $entry = $archive.CreateEntry($entryName, [IO.Compression.CompressionLevel]::Optimal)
            $entry.LastWriteTime = $epoch
            $in = [IO.File]::OpenRead($file.FullName)
            $out = $entry.Open()
            try { $in.CopyTo($out) } finally { $out.Dispose(); $in.Dispose() }
        }
    } finally { $archive.Dispose() }
} finally { $stream.Dispose() }

Write-Output "staged: $root"
Write-Output "zip:    $zip"
