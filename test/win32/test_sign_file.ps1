param(
    [Parameter(Mandatory = $true)]
    [string]$ScriptPath
)

$ErrorActionPreference = 'Stop'
$root = Join-Path $env:TEMP ('anitty-sign-test-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $root | Out-Null
try {
    $exe = Join-Path $root 'anitty.exe'
    [IO.File]::WriteAllBytes($exe, [byte[]](0..31))
    $githubEnv = Join-Path $root 'github-env.txt'

    $saved = @{}
    foreach ($name in @(
        'GITHUB_ENV', 'ALLOW_UNSIGNED_RELEASE',
        'SIGNPATH_API_TOKEN', 'SIGNPATH_ORGANIZATION_ID',
        'SIGNPATH_PROJECT_SLUG', 'SIGNPATH_SIGNING_POLICY_SLUG',
        'WINDOWS_PFX_BASE64', 'AZURE_SIGNING_ENDPOINT',
        'AZURE_SIGNING_ACCOUNT', 'AZURE_CERT_PROFILE'
    )) {
        $saved[$name] = [Environment]::GetEnvironmentVariable($name)
        [Environment]::SetEnvironmentVariable($name, $null)
    }

    $env:GITHUB_ENV = $githubEnv
    $env:ALLOW_UNSIGNED_RELEASE = 'true'
    & $ScriptPath -FilePath $exe
    if ($LASTEXITCODE -ne 0) { throw "unsigned fallback exited $LASTEXITCODE" }

    $result = Get-Content -LiteralPath $githubEnv -Raw
    if ($result -notmatch 'CODESIGNED=false') {
        throw "expected CODESIGNED=false, got: $result"
    }

    $failSigner = Join-Path $root 'fail-signer.ps1'
    Set-Content -LiteralPath $failSigner -Value 'throw "forced signing failure"' -Encoding utf8
    $wrapper = Join-Path (Split-Path -Parent $ScriptPath) 'sign-release.ps1'
    & $wrapper -FilePath $exe -SignerScript $failSigner
    if ($LASTEXITCODE -ne 0) { throw "failed-signing fallback exited $LASTEXITCODE" }

    $result = Get-Content -LiteralPath $githubEnv -Raw
    if (($result | Select-String -Pattern 'CODESIGNED=false' -AllMatches).Matches.Count -lt 2) {
        throw "expected failed signer to append CODESIGNED=false, got: $result"
    }

    Write-Host 'sign-file unsigned fallback tests passed'
} finally {
    foreach ($entry in $saved.GetEnumerator()) {
        [Environment]::SetEnvironmentVariable($entry.Key, $entry.Value)
    }
    Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
}
