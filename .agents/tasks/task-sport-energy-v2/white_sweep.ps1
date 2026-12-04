param()
$root = "c:\Users\kossa\OneDrive\Desktop\mobile_application"
$targets = @(
  'lib\pages\subscription_page.dart',
  'lib\pages\athlete\recovery_score_page.dart','lib\pages\athlete\rpe_feedback_page.dart','lib\pages\athlete\workout_summary_page.dart',
  'lib\pages\auth\forgot_password_page.dart',
  'lib\pages\coach\assign_program_page.dart','lib\pages\coach\coach_programs_page.dart',
  'lib\pages\diet\calories_page.dart','lib\pages\diet\diet_page.dart','lib\pages\diet\meal_journal_page.dart','lib\pages\diet\meal_plan_page.dart','lib\pages\diet\nutrition_tips_page.dart','lib\pages\diet\ramadan_mode_page.dart','lib\pages\diet\water_tracker_page.dart',
  'lib\pages\nutritionist\nutritionist_athletes_page.dart','lib\pages\nutritionist\nutritionist_meals_page.dart',
  'lib\pages\progress\body_metrics_page.dart','lib\pages\progress\progress_charts_page.dart','lib\pages\progress\progress_page.dart',
  'lib\pages\workout\workout_page.dart',
  'lib\widgets\add_edit_workout_dialog.dart','lib\widgets\imc_card.dart','lib\widgets\common\premium_guard.dart'
)
$targets += (Get-ChildItem (Join-Path $root 'lib\pages\admin') -Filter *.dart | ForEach-Object { 'lib\pages\admin\' + $_.Name })
$targets += (Get-ChildItem (Join-Path $root 'lib\pages\social') -Filter *.dart | ForEach-Object { 'lib\pages\social\' + $_.Name })

function AddImport([string]$text, [string]$rel) {
  if ($text -match 'sport_energy_colors') { return $text }
  $depth = ($rel -split '\\').Count - 1
  $prefix = (1..$depth | ForEach-Object { '../' }) -join ''
  $imp = "import '$($prefix)theme/sport_energy_colors.dart';"
  $m = [regex]::Matches($text, '(?m)^import [^\r\n]+;\r?\n')
  if ($m.Count -gt 0) {
    $last = $m[$m.Count - 1]
    return $text.Insert($last.Index + $last.Length, "$imp`r`n")
  }
  return "$imp`r`n" + $text
}

foreach ($rel in $targets) {
  $f = Join-Path $root $rel
  if (-not (Test-Path $f)) { Write-Output "MISSING $rel"; continue }
  $lines = [System.IO.File]::ReadAllLines($f)
  $n = $lines.Length
  $changed = $false

  for ($i = 0; $i -lt $n; $i++) {
    $line = $lines[$i]
    $new = $line

    # --- nearest opener above (within 8 lines) ---
    $opener = $null
    for ($j = $i - 1; $j -ge [Math]::Max(0, $i - 8); $j--) {
      if ($lines[$j] -match 'TextStyle\(') { $opener = 'text'; break }
      if ($lines[$j] -match 'BoxDecoration\(|Container\(|CircleAvatar\(') { $opener = 'fill'; break }
      if ($lines[$j] -match 'gradient:') { $opener = 'gradient'; break }
    }

    # --- is there a lime fill nearby above (within 15 lines)? ---
    $onLime = $false
    for ($j = $i - 1; $j -ge [Math]::Max(0, $i - 15); $j--) {
      if ($lines[$j] -match 'SportEnergyColors\.lime' -and $lines[$j] -match '(color:|colors:|backgroundColor:|activeColor:)') { $onLime = $true; break }
    }

    # --- foreground white on lime/grey buttons & appbars ---
    if ($new -match 'foregroundColor:\s*Colors\.white\b') {
      $bg = $null
      for ($j = $i - 1; $j -ge [Math]::Max(0, $i - 8); $j--) {
        if ($lines[$j] -match 'backgroundColor:\s*(.+?),') { $bg = $Matches[1].Trim(); break }
      }
      if ($bg -and ($bg -match 'SportEnergyColors\.lime' -or $bg -match 'Colors\.grey')) {
        $new = $new -replace 'foregroundColor:\s*Colors\.white\b', 'foregroundColor: SportEnergyColors.onLime'
      }
    }

    # --- background/fill whites and light greys ---
    if ($new -match 'backgroundColor:\s*Colors\.white\b') {
      $new = $new -replace 'backgroundColor:\s*Colors\.white\b', 'backgroundColor: SportEnergyColors.surface'
    }
    if ($new -match 'backgroundColor:\s*Colors\.grey\b') {
      $new = $new -replace 'backgroundColor:\s*Colors\.grey\b', 'backgroundColor: SportEnergyColors.surfaceElevated'
    }
    if ($new -match 'fillColor:\s*Colors\.grey\[50\]') {
      $new = $new -replace 'fillColor:\s*Colors\.grey\[50\]', 'fillColor: SportEnergyColors.surfaceElevated'
    }
    if ($new -match 'backgroundColor:\s*Colors\.grey\[200\]') {
      $new = $new -replace 'backgroundColor:\s*Colors\.grey\[200\]', 'backgroundColor: SportEnergyColors.surfaceElevated'
    }
    if ($opener -eq 'fill' -and $new -match '^\s*color:\s*Colors\.white,?\s*$') {
      $new = $new -replace 'color:\s*Colors\.white\b', 'color: SportEnergyColors.surface'
    }
    if ($opener -eq 'fill' -and $new -match '^\s*color:\s*Colors\.grey\[(50|100|200)\],?\s*$') {
      $new = $new -replace 'color:\s*Colors\.grey\[50\]', 'color: SportEnergyColors.surface'
      $new = $new -replace 'color:\s*Colors\.grey\[100\]', 'color: SportEnergyColors.surface'
      $new = $new -replace 'color:\s*Colors\.grey\[200\]', 'color: SportEnergyColors.surfaceElevated'
    }

    # --- white text / icons ---
    if ($new -match 'Colors\.white' -and $new -notmatch 'foregroundColor|backgroundColor|fillColor') {
      if ($onLime) {
        $new = $new -replace 'Colors\.white70', 'SportEnergyColors.onLime.withValues(alpha: 0.7)'
        $new = $new -replace 'Colors\.white\.withValues\(alpha:\s*0\.9\)', 'SportEnergyColors.onLime.withValues(alpha: 0.9)'
        $new = $new -replace 'Colors\.white\b', 'SportEnergyColors.onLime'
      } elseif ($opener -ne 'fill') {
        $new = $new -replace 'Colors\.white70', 'SportEnergyColors.textSecondary'
        $new = $new -replace 'Colors\.white\b', 'SportEnergyColors.textPrimary'
      }
    }

    # --- grey text/icons/borders -> tokens ---
    if ($new -match 'Colors\.grey') {
      $new = $new -replace 'Colors\.grey\.withValues\(alpha:\s*0\.15\)', 'SportEnergyColors.outline.withValues(alpha: 0.15)'
      $new = $new -replace 'Colors\.grey\.withValues\(alpha:\s*0\.1\)', 'SportEnergyColors.outline.withValues(alpha: 0.1)'
      $new = $new -replace 'Border\.all\(color:\s*Colors\.grey\[300\]!', 'Border.all(color: SportEnergyColors.outline'
      $new = $new -replace 'Border\.all\(color:\s*Colors\.grey\b', 'Border.all(color: SportEnergyColors.outline'
      $new = $new -replace 'Colors\.grey\[600\]', 'SportEnergyColors.textSecondary'
      $new = $new -replace 'Colors\.grey\[700\]', 'SportEnergyColors.textSecondary'
      $new = $new -replace 'Colors\.grey\[400\]', 'SportEnergyColors.textSecondary'
      $new = $new -replace 'Colors\.grey\[300\]', 'SportEnergyColors.textSecondary'
      $new = $new -replace 'Colors\.grey\.shade400', 'SportEnergyColors.textSecondary'
      $new = $new -replace 'Colors\.grey\.shade700', 'SportEnergyColors.textSecondary'
      $new = $new -replace '(?<![\w\[])Colors\.grey(?![\w\[])', 'SportEnergyColors.textSecondary'
    }

    if ($new -ne $line) { $lines[$i] = $new; $changed = $true }
  }

  if ($changed) {
    $text = ($lines -join "`r`n")
    $text = AddImport $text $rel
    [System.IO.File]::WriteAllText($f, $text)
    Write-Output "UPDATED $rel"
  }
}
