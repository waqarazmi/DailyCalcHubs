$scratchDir = Join-Path (Get-Location) "scratch"
$files = Get-ChildItem -Recurse -Filter "*.html" | Where-Object { 
    (-not $_.FullName.StartsWith($scratchDir)) -and ($_.Name -ne "404.html") 
}

$layoutA_count = 0
$layoutB_count = 0
$other_count = 0

foreach ($f in $files) {
    $c = [System.IO.File]::ReadAllText($f.FullName)
    if ($c.Contains('footer-legal-links')) {
        $layoutA_count++
    } elseif ($c.Contains('<h5>Legal &amp; About</h5>') -or $c.Contains('<h5>قانوني وعن الموقع</h5>') -or $c.Contains('Legal & About')) {
        $layoutB_count++
    } else {
        $other_count++
        Write-Output "Other layout in: $($f.FullName)"
    }
}

Write-Output "Layout A (footer-legal-links): $layoutA_count"
Write-Output "Layout B (footer-col Legal): $layoutB_count"
Write-Output "Other: $other_count"
Write-Output "Total: $($files.Count)"
