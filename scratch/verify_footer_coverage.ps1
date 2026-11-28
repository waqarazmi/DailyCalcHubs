$scratchDir = Join-Path (Get-Location) "scratch"
$files = Get-ChildItem -Recurse -Filter "*.html" | Where-Object { 
    (-not $_.FullName.StartsWith($scratchDir)) -and ($_.Name -ne "404.html") 
}

$alreadyHas = 0
$canLayoutA = 0
$canLayoutB = 0
$uncovered = [System.Collections.Generic.List[string]]::new()

foreach ($f in $files) {
    $c = [System.IO.File]::ReadAllText($f.FullName)
    if ($c.Contains('cookie-settings')) {
        $alreadyHas++
    } elseif ($c.Contains('<div class="footer-legal-links">')) {
        $canLayoutA++
    } elseif ($c.Contains('/disclaimer/')) {
        $canLayoutB++
    } else {
        $uncovered.Add($f.FullName)
    }
}

Write-Output "Already has cookie-settings: $alreadyHas"
Write-Output "Can update via Layout A: $canLayoutA"
Write-Output "Can update via Layout B: $canLayoutB"
Write-Output "Uncovered files: $($uncovered.Count)"
foreach ($u in $uncovered) {
    Write-Output "Uncovered: $u"
}
