# run_phone.ps1 - Detecte le premier telephone Android connecte et lance l'app
# vers FastAPI (:8000, gateway version_cloud) via l'IP Wi-Fi du PC.
# Options transmises a run_app.ps1 : -Port, -AdbReverse.
# Usage:
#   .\run_phone.ps1
#   .\run_phone.ps1 -AdbReverse            -> USB (adb reverse tcp:8000), cible localhost
#   .\run_phone.ps1 -Port 3000             -> cibler Express (API de reference)
param(
    [int]$Port = 8000,
    [switch]$AdbReverse
)
Set-Location $PSScriptRoot

$devicesJson = & flutter devices --machine | Out-String
try {
    $devices = $devicesJson | ConvertFrom-Json
} catch {
    Write-Host "Impossible de lire la liste des appareils Flutter." -ForegroundColor Red
    exit 1
}

$phone = $devices | Where-Object {
    $_.targetPlatform -match '^android' -and -not $_.emulator
} | Select-Object -First 1

if (-not $phone) {
    Write-Host "Aucun telephone Android physique detecte. Branchez-le en USB (debogage USB active) puis relancez." -ForegroundColor Red
    exit 1
}

Write-Host "Telephone detecte : $($phone.name) ($($phone.id))" -ForegroundColor Green
& "$PSScriptRoot\run_app.ps1" -d $phone.id -Port $Port -AdbReverse:$AdbReverse
