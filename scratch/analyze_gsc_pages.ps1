$gscDir = "c:\Users\HP\.gemini\antigravity\scratch\DailyCalcHubs_Live\scratch\gsc_export_20261109"
$gscPages = Import-Csv (Join-Path $gscDir "Pages.csv") -Encoding UTF8

$sitemapXml = [xml](Get-Content "sitemap.xml" -Encoding UTF8)
$canonicalList = $sitemapXml.urlset.url.loc | ForEach-Object { $_.Trim() }

Write-Output "Total GSC Page Rows: $($gscPages.Count)"
Write-Output "Total Canonical URLs: $($canonicalList.Count)"

$gscUrlList = $gscPages | ForEach-Object { $_.'Top pages'.Trim() }

# Check how many GSC URLs match canonical list exactly
$matchedCanonicals = @()
$unmatchedGscUrls = @()

foreach ($gp in $gscPages) {
    $u = $gp.'Top pages'.Trim()
    if ($canonicalList -contains $u) {
        $matchedCanonicals += $gp
    } else {
        $unmatchedGscUrls += $gp
    }
}

Write-Output "GSC rows that exactly match an active canonical URL: $($matchedCanonicals.Count)"
Write-Output "GSC rows that DO NOT match any active canonical URL: $($unmatchedGscUrls.Count)"

if ($unmatchedGscUrls.Count -gt 0) {
    Write-Output "`n=== UNMATCHED GSC URLS ==="
    $unmatchedGscUrls | Format-Table 'Top pages', Clicks, Impressions, CTR, Position -AutoSize
}

# Now check which active canonicals have GSC data vs which do not
$canonicalsWithGsc = @()
$canonicalsWithoutGsc = @()

foreach ($can in $canonicalList) {
    $found = $gscPages | Where-Object { $_.'Top pages'.Trim() -eq $can }
    if ($found) {
        $canonicalsWithGsc += [ordered]@{
            Canonical = $can
            Clicks = [int]$found.Clicks
            Impressions = [int]$found.Impressions
            CTR = $found.CTR
            Position = [double]$found.Position
        }
    } else {
        $canonicalsWithoutGsc += $can
    }
}

Write-Output "`nActive Canonical Pages WITH GSC Data: $($canonicalsWithGsc.Count)"
Write-Output "Active Canonical Pages WITHOUT GSC Data: $($canonicalsWithoutGsc.Count)"

$report = [ordered]@{
    MatchedGscRowsCount = $matchedCanonicals.Count
    UnmatchedGscRowsCount = $unmatchedGscUrls.Count
    CanonicalsWithGscCount = $canonicalsWithGsc.Count
    CanonicalsWithoutGscCount = $canonicalsWithoutGsc.Count
    UnmatchedGscUrls = $unmatchedGscUrls
    CanonicalsWithGsc = $canonicalsWithGsc
    CanonicalsWithoutGsc = $canonicalsWithoutGsc
}

$report | ConvertTo-Json -Depth 5 | Set-Content "scratch/pages_audit_comparison.json" -Encoding UTF8
