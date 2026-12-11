param(
    [Parameter(Mandatory = $true)]
    [string[]]$FilePath,

    [Parameter(Mandatory = $true)]
    [string]$SignerScript
)

$ErrorActionPreference = 'Stop'

try {
    & $SignerScript -FilePath $FilePath
    if ($LASTEXITCODE -ne 0) {
        throw "signer exited with code $LASTEXITCODE"
    }
} catch {
    if ($env:ALLOW_UNSIGNED_RELEASE -ne 'true') { throw }
    Write-Warning "Authenticode signing failed; continuing with unsigned release because ALLOW_UNSIGNED_RELEASE=true. $($_.Exception.Message)"
    if ($env:GITHUB_ENV) {
        [IO.File]::AppendAllText($env:GITHUB_ENV, "CODESIGNED=false`n")
    }
}
