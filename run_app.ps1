# run_app.ps1 - Lance Sport Energy avec l'API MongoDB
# Usage:
#   .\run_app.ps1                    -> Chrome (http://localhost:3000)
#   .\run_app.ps1 -d chrome          -> navigateur web
#   .\run_app.ps1 -d emulator        -> emulateur Android (http://10.0.2.2:3000)
#   .\run_app.ps1 -d <device-id>     -> telephone Android reel (IP Wi-Fi du PC)
#   .\run_app.ps1 -d <device-id> -ApiUrl http://192.168.1.116:3000

param(
    [string]$d = "chrome",
    [string]$ApiUrl = ""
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
    if ($dotEnv.ContainsKey("MONGO_API_URL") -and $dotEnv["MONGO_API_URL"]) {
        $ApiUrl = $dotEnv["MONGO_API_URL"]
    } elseif ($d -match '^(chrome|web-server|windows|linux|macos)$') {
        $ApiUrl = "http://localhost:3000"
    } elseif ($d -match '^emulator') {
        $ApiUrl = "http://10.0.2.2:3000"
    } else {
        $lanIp = Get-LanIPv4
        if (-not $lanIp) {
            Write-Host "Impossible de detecter l'IP Wi-Fi du PC. Passez -ApiUrl http://<IP>:3000" -ForegroundColor Red
            exit 1
        }
        $ApiUrl = "http://${lanIp}:3000"
    }
}

Write-Host ""
Write-Host "=== Sport Energy ===" -ForegroundColor Green
Write-Host "Device    : $d"
Write-Host "API MongoDB: $ApiUrl"
Write-Host ""
Write-Host "Verification de l'API..." -ForegroundColor Yellow
try {
    $health = Invoke-RestMethod -Uri "$ApiUrl/api/health" -TimeoutSec 5
    Write-Host "API OK (base: $($health.database), exercices: $($health.collections.exercises))" -ForegroundColor Green
} catch {
    Write-Host "ATTENTION: API injoignable sur $ApiUrl." -ForegroundColor Red
    Write-Host "Lancez d'abord : cd server ; npm start" -ForegroundColor Yellow
    Write-Host "Sur telephone reel : meme Wi-Fi que le PC et port 3000 autorise dans le pare-feu Windows." -ForegroundColor Yellow
}

$flutterArgs = @("run", "-d", $d, "--dart-define=MONGO_API_URL=$ApiUrl")
Write-Host "Lancement..." -ForegroundColor Yellow
& flutter @flutterArgs
