$repoData = Get-Content "scratch/repo_html_inventory.json" -Raw -Encoding UTF8 | ConvertFrom-Json | Where-Object { $_.RelPath -ne "404.html" }

$enPages = $repoData | Where-Object { -not $_.RelPath.StartsWith("ar/") }
$arPages = $repoData | Where-Object { $_.RelPath.StartsWith("ar/") }

Write-Output "Total EN pages: $($enPages.Count)"
Write-Output "Total AR pages: $($arPages.Count)"

$pairs = @()
foreach ($en in $enPages) {
    $expectedArRel = "ar/" + $en.RelPath
    $ar = $arPages | Where-Object { $_.RelPath -eq $expectedArRel }
    $pairs += [ordered]@{
        EnRel = $en.RelPath
        EnUrl = $en.Canonical
        ArRel = if ($ar) { $ar.RelPath } else { "MISSING" }
        ArUrl = if ($ar) { $ar.Canonical } else { "MISSING" }
    }
}

$missingAr = $pairs | Where-Object { $_.ArRel -eq "MISSING" }
Write-Output "Missing AR pairs: $($missingAr.Count)"

$pairs | ConvertTo-Json -Depth 3 | Set-Content "scratch/bilingual_page_pairs.json" -Encoding UTF8
Write-Output "Saved 64 bilingual page pairs to scratch/bilingual_page_pairs.json"
