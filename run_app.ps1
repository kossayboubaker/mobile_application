# run_app.ps1 - Lance Sport Energy avec toutes les features actives
# Usage:
#   .\run_app.ps1              -> device auto
#   .\run_app.ps1 -d chrome    -> navigateur web
#   .\run_app.ps1 -d emulator  -> emulateur Android

param([string]$d = "chrome")

Set-Location $PSScriptRoot

$envFile = ".env"
if (-not (Test-Path $envFile)) {
    Write-Host "ERREUR : .env introuvable. Copiez .env.example en .env." -ForegroundColor Red
    exit 1
}

$vars = @{}
Get-Content $envFile | ForEach-Object {
    $line = $_.Trim()
    if ($line -and -not $line.StartsWith("#")) {
        $parts = $line -split "=", 2
        if ($parts.Length -eq 2) {
            $vars[$parts[0].Trim()] = $parts[1].Trim()
        }
    }
}

Write-Host ""
Write-Host "=== Sport Energy ===" -ForegroundColor Green
Write-Host "Device : $d"
Write-Host "Supabase : $($vars['SUPABASE_URL'])"
$aiStatus = if ($vars['OPENROUTER_API_KEY']) { "OpenRouter OK" } else { "Non configure" }
Write-Host "IA : $aiStatus"
Write-Host ""

$dartDefines = @()
if ($vars['SUPABASE_URL'])          { $dartDefines += "--dart-define=SUPABASE_URL=$($vars['SUPABASE_URL'])" }
if ($vars['SUPABASE_ANON_KEY'])     { $dartDefines += "--dart-define=SUPABASE_ANON_KEY=$($vars['SUPABASE_ANON_KEY'])" }
if ($vars['OPENROUTER_API_KEY'])    { $dartDefines += "--dart-define=OPENROUTER_API_KEY=$($vars['OPENROUTER_API_KEY'])" }

$flutterArgs = @("run", "-d", $d) + $dartDefines
Write-Host "Lancement..." -ForegroundColor Yellow
& flutter @flutterArgs
