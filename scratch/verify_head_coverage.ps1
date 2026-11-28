$scratchDir = Join-Path (Get-Location) "scratch"
$files = Get-ChildItem -Recurse -Filter "*.html" | Where-Object { 
    (-not $_.FullName.StartsWith($scratchDir)) -and ($_.Name -ne "404.html") 
}

$hasRegion = 0
$hasOldDefault = 0
$otherHead = [System.Collections.Generic.List[string]]::new()

foreach ($f in $files) {
    $c = [System.IO.File]::ReadAllText($f.FullName)
    if ($c.Contains("'region': [")) {
        $hasRegion++
    } elseif ($c.Contains("gtag('consent', 'default'")) {
        $hasOldDefault++
    } else {
        $otherHead.Add($f.FullName)
    }
}

Write-Output "Has region: $hasRegion"
Write-Output "Has old default: $hasOldDefault"
Write-Output "Other head: $($otherHead.Count)"
foreach ($o in $otherHead) {
    Write-Output "Other head: $o"
}
