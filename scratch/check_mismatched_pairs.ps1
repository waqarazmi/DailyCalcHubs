$repoData = Get-Content "scratch/repo_html_inventory.json" -Raw -Encoding UTF8 | ConvertFrom-Json | Where-Object { $_.RelPath -ne "404.html" }

$enPages = $repoData | Where-Object { -not $_.RelPath.StartsWith("ar/") }
$arPages = $repoData | Where-Object { $_.RelPath.StartsWith("ar/") }

Write-Output "=== EN PAGES WITHOUT EXACT 'ar/' MATCH ==="
foreach ($en in $enPages) {
    $expectedAr = "ar/" + $en.RelPath
    if (-not ($arPages | Where-Object { $_.RelPath -eq $expectedAr })) {
        Write-Output "EN: $($en.RelPath) -> $($en.Canonical)"
    }
}

Write-Output "`n=== AR PAGES WITHOUT EXACT EN MATCH ==="
foreach ($ar in $arPages) {
    $expectedEn = $ar.RelPath.Substring(3)
    if (-not ($enPages | Where-Object { $_.RelPath -eq $expectedEn })) {
        Write-Output "AR: $($ar.RelPath) -> $($ar.Canonical)"
    }
}
