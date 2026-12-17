#requires -Version 7.2
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    foreach ($program in 'git','cmake','ninja','curl.exe','tar.exe') {
        Get-Command $program -ErrorAction Stop | Out-Null
    }
    foreach ($step in 'prepare','build-host','compat','build-native','package','verify') {
        Write-Host "==> $step"
        # Isolate the Windows compiler environment from the Android toolchain.
        & "$PSHOME/pwsh.exe" -NoProfile -File "$PSScriptRoot/$step.ps1"
        if ($LASTEXITCODE) {throw "Falha na etapa $step."}
    }
} finally {
    Pop-Location
}
