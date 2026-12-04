param()
$root = "c:\Users\kossa\OneDrive\Desktop\mobile_application"
Get-ChildItem -Recurse (Join-Path $root 'lib') -Filter *.dart | ForEach-Object {
  $f = $_.FullName
  $lines = [System.IO.File]::ReadAllLines($f)
  for ($i=0; $i -lt $lines.Length; $i++) {
    if ($lines[$i] -match 'Colors\.white|Colors\.grey') {
      Write-Output ("{0}:{1}: {2}" -f $f.Substring($root.Length+1), ($i+1), $lines[$i].Trim())
    }
  }
}
