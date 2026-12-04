param()
$root = "c:\Users\kossa\OneDrive\Desktop\mobile_application"
$files = Get-ChildItem -Recurse (Join-Path $root 'lib') -Filter *.dart |
  Select-String -Pattern '0xFF2E7D32|0xFF4CAF50' -List |
  Select-Object -ExpandProperty Path -Unique

foreach ($f in $files) {
  $t = [System.IO.File]::ReadAllText($f)
  $orig = $t
  $t = $t -replace 'const\s+Color\(0xFF2E7D32\)', 'SportEnergyColors.lime'
  $t = $t -replace 'Color\(0xFF2E7D32\)', 'SportEnergyColors.lime'
  $t = $t -replace 'const\s+Color\(0xFF4CAF50\)', 'SportEnergyColors.limeMuted'
  $t = $t -replace 'Color\(0xFF4CAF50\)', 'SportEnergyColors.limeMuted'
  if ($t -ne $orig) {
    if ($t -notmatch 'sport_energy_colors') {
      # compute relative depth from lib/
      $rel = $f.Substring((Join-Path $root 'lib').Length + 1)
      $depth = ($rel -split '\\').Count - 1  # dirs above file
      $prefix = ('..\' * $depth)
      $imp = "import '$($prefix.Replace('\','/'))theme/sport_energy_colors.dart';"
      # insert after last import line
      $matches2 = [regex]::Matches($t, '(?m)^import [^\r\n]+;\r?\n')
      if ($matches2.Count -gt 0) {
        $last = $matches2[$matches2.Count - 1]
        $insertAt = $last.Index + $last.Length
        $t = $t.Insert($insertAt, "$imp`r`n")
      } else {
        $t = "$imp`r`n" + $t
      }
    }
    [System.IO.File]::WriteAllText($f, $t)
    Write-Output "UPDATED $f"
  }
}
