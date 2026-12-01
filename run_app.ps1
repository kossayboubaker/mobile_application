# run_app.ps1 — Lance l'application Sport Energy avec la configuration Supabase
# Lit les variables depuis .env (ignoré par git) et les passe à flutter run.
# Usage : .\run_app.ps1  (ou .\run_app.ps1 -d chrome)

param(
    [string]$Device = ""
)

$envFile = ".env"

if (-not (Test-Path $envFile)) {
    Write-Host "ERREUR : $envFile introuvable. Copiez .env.example en .env et remplissez les valeurs." -ForegroundColor Red
    exit 1
}

# Parser le .env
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

$required = @("SUPABASE_URL", "SUPABASE_ANON_KEY")
foreach ($name in $required) {
    if (-not $vars[$name]) {
        Write-Host "ERREUR : $name manquant dans .env" -ForegroundColor Red
        exit 1
    }
}

Write-Host "=== Sport Energy ===" -ForegroundColor Green
Write-Host "Supabase : $($vars['SUPABASE_URL'])"
Write-Host "Lancement de flutter run..." -ForegroundColor Yellow

$deviceArg = if ($Device) { @("-d", $Device) } else { @() }

flutter run @deviceArg `
    --dart-define="SUPABASE_URL=$($vars['SUPABASE_URL'])" `
    --dart-define="SUPABASE_ANON_KEY=$($vars['SUPABASE_ANON_KEY'])"
