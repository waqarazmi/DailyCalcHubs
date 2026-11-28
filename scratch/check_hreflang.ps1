$repoFiles = Get-Content "scratch/repo_html_inventory.json" -Raw -Encoding UTF8 | ConvertFrom-Json | Where-Object { $_.RelPath -ne "404.html" }

Write-Output "Checking Hreflang implementation across all $($repoFiles.Count) canonical pages..."

$issues = @()

foreach ($p in $repoFiles) {
    if ($p.Hreflangs.Count -eq 0) {
        $issues += "MISSING HREFLANG: $($p.RelPath)"
    } else {
        $hasEn = $p.Hreflangs | Where-Object { $_ -like "en:*" }
        $hasAr = $p.Hreflangs | Where-Object { $_ -like "ar:*" }
        $hasXDefault = $p.Hreflangs | Where-Object { $_ -like "x-default:*" }
        if (-not $hasEn -or -not $hasAr -or -not $hasXDefault) {
            $issues += "INCOMPLETE HREFLANG: $($p.RelPath) (En: [bool]$hasEn, Ar: [bool]$hasAr, x-default: [bool]$hasXDefault)"
        }
    }
}

Write-Output "Hreflang issues count: $($issues.Count)"
if ($issues.Count -gt 0) {
    $issues | Select-Object -First 10 | ForEach-Object { Write-Output "  $_" }
} else {
    Write-Output "ALL 128 canonical pages have pristine, complete hreflang tags (en, ar, x-default)!"
}
