# run_app.ps1 — Lance Sport Energy avec toutes les features (Supabase + IA)
# Usage :
#   .\run_app.ps1              → choisit le device automatiquement
#   .\run_app.ps1 -d chrome    → navigateur web
#   .\run_app.ps1 -d emulator  → émulateur Android
#   .\run_app.ps1 -release     → build release (plus rapide)

param(
    [string]$Device  = "",
    [switch]$Release = $false
)

Set-Location $PSScriptRoot

# --- Lire le .env ---
$envFile = ".env"
if (-not (Test-Path $envFile)) {
    Write-Host "ERREUR : .env introuvable." -ForegroundColor Red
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

# --- Vérifier les variables obligatoires ---
$required = @("SUPABASE_URL", "SUPABASE_ANON_KEY")
foreach ($name in $required) {
    if (-not $vars[$name]) {
        Write-Host "ERREUR : $name manquant dans .env" -ForegroundColor Red
        exit 1
    }
}

# --- Afficher la config ---
Write-Host ""
Write-Host "╔══════════════════════════════════════╗" -ForegroundColor Green
Write-Host "║        Sport Energy — Lancement       ║" -ForegroundColor Green
Write-Host "╚══════════════════════════════════════╝" -ForegroundColor Green
Write-Host "  Supabase  : $($vars['SUPABASE_URL'])"
$aiStatus = if ($vars['OPENROUTER_API_KEY']) { "OpenRouter ✅ (IA active)" } else { "Non configuré ⚠️ (mode fallback)" }
Write-Host "  IA        : $aiStatus"
Write-Host ""

# --- Construire les arguments flutter ---
$defines = @(
    "--dart-define=SUPABASE_URL=$($vars['SUPABASE_URL'])",
    "--dart-define=SUPABASE_ANON_KEY=$($vars['SUPABASE_ANON_KEY'])"
)

if ($vars['OPENROUTER_API_KEY']) {
    $defines += "--dart-define=OPENROUTER_API_KEY=$($vars['OPENROUTER_API_KEY'])"
}
if ($vars['GROQ_API_KEY']) {
    $defines += "--dart-define=GROQ_API_KEY=$($vars['GROQ_API_KEY'])"
}

$modeArg  = if ($Release) { "--release" } else { "--debug" }
$deviceArgs = if ($Device) { @("-d", $Device) } else { @() }

# --- Lancer ---
$cmd = @("flutter", "run", $modeArg) + $deviceArgs + $defines
Write-Host "Commande : $($cmd -join ' ')" -ForegroundColor DarkGray
Write-Host ""
& flutter run $modeArg @deviceArgs @defines
