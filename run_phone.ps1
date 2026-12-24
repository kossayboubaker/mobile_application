# run_phone.ps1 - Detecte le premier telephone Android connecte et lance l'app
# avec l'IP Wi-Fi du PC (API MongoDB sur le port 3000).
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
& "$PSScriptRoot\run_app.ps1" -d $phone.id
