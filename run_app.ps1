# run_app.ps1 - Lance Sport Energy avec l'API FastAPI (gateway version_cloud).
# FastAPI (:8000) sert les modules migres et proxifie le reste vers Express (:3000).
# Usage:
#   .\run_app.ps1                              -> Chrome (http://localhost:8000)
#   .\run_app.ps1 -d chrome                    -> navigateur web
#   .\run_app.ps1 -d emulator                  -> emulateur Android (http://10.0.2.2:8000)
#   .\run_app.ps1 -d <device-id>               -> telephone Android reel (IP Wi-Fi du PC) sur :8000
#   .\run_app.ps1 -d <device-id> -Port 3000    -> cibler Express (API de reference)
#   .\run_app.ps1 -d <device-id> -AdbReverse   -> USB + adb reverse (evite le Wi-Fi), cible localhost
#   .\run_app.ps1 -d <device-id> -ApiUrl http://192.168.1.116:8000
#
# Priorite de l'URL : -ApiUrl  >  -AdbReverse  >  .env MONGO_API_URL  >  detection.

param(
    [string]$d = "chrome",
    [int]$Port = 8000,
    [string]$ApiUrl = "",
    [switch]$AdbReverse
)

Set-Location $PSScriptRoot

function Get-LanIPv4 {
    $config = Get-NetIPConfiguration -ErrorAction SilentlyContinue |
        Where-Object { $_.IPv4DefaultGateway -ne $null -and $_.IPv4Address -ne $null } |
        Sort-Object { $_.InterfaceMetric } |
        Select-Object -First 1
    if ($config) {
        return ($config.IPv4Address | Where-Object { $_.IPAddress -notlike '169.254.*' } | Select-Object -First 1).IPAddress
    }
    return $null
}

$dotEnv = @{}
if (Test-Path ".env") {
    Get-Content ".env" | ForEach-Object {
        $line = $_.Trim()
        if ($line -and -not $line.StartsWith("#")) {
            $parts = $line -split "=", 2
            if ($parts.Length -eq 2) {
                $dotEnv[$parts[0].Trim()] = $parts[1].Trim()
            }
        }
    }
}

if (-not $ApiUrl) {
    if ($AdbReverse) {
        $ApiUrl = "http://localhost:$Port"
    } elseif ($dotEnv.ContainsKey("MONGO_API_URL") -and $dotEnv["MONGO_API_URL"]) {
        $ApiUrl = $dotEnv["MONGO_API_URL"]
    } elseif ($d -match '^(chrome|web-server|windows|linux|macos)$') {
        $ApiUrl = "http://localhost:$Port"
    } elseif ($d -match '^emulator') {
        $ApiUrl = "http://10.0.2.2:$Port"
    } else {
        $lanIp = Get-LanIPv4
        if (-not $lanIp) {
            Write-Host "Impossible de detecter l'IP Wi-Fi du PC. Passez -ApiUrl http://<IP>:$Port" -ForegroundColor Red
            exit 1
        }
        $ApiUrl = "http://${lanIp}:$Port"
    }
}

if ($AdbReverse) {
    Write-Host "Configuration adb reverse tcp:$Port tcp:$Port ..." -ForegroundColor Yellow
    & adb reverse "tcp:$Port" "tcp:$Port"
}

Write-Host ""
Write-Host "=== Sport Energy ===" -ForegroundColor Green
Write-Host "Device     : $d"
Write-Host "API        : $ApiUrl"
Write-Host ""

Write-Host "Verification de l'API..." -ForegroundColor Yellow
try {
    $health = Invoke-RestMethod -Uri "$ApiUrl/api/health" -TimeoutSec 5
    Write-Host "API OK (service: $($health.service), base: $($health.database))" -ForegroundColor Green
} catch {
    Write-Host "ATTENTION: API injoignable sur $ApiUrl." -ForegroundColor Red
    Write-Host "FastAPI : python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --app-dir backend" -ForegroundColor Yellow
    Write-Host "Express : cd server ; npm start   (API de reference, port 3000)" -ForegroundColor Yellow
    Write-Host "Telephone reel : meme Wi-Fi que le PC et port $Port autorise dans le pare-feu Windows." -ForegroundColor Yellow
}

$flutterArgs = @("run", "-d", $d, "--dart-define=MONGO_API_URL=$ApiUrl")
Write-Host "Lancement..." -ForegroundColor Yellow
& flutter @flutterArgs
