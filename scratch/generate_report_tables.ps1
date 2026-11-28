[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$queries = Get-Content "scratch/queries_complete_analysis.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$pages = Get-Content "scratch/page_complete_seo_audit.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$gscPages = Import-Csv "scratch/gsc_export_20261109/Pages.csv" -Encoding UTF8

Write-Output "Queries count: $($queries.Count)"
Write-Output "Pages count: $($pages.Count)"
Write-Output "GSC Pages rows: $($gscPages.Count)"

# Let's verify top queries table markdown
$sbQueries = [System.Text.StringBuilder]::new()
$sbQueries.AppendLine("| # | Query | Language | Clicks | Imp | CTR | Position | Intent | Cluster | Mapped Target Page | Confidence | Treatment |") | Out-Null
$sbQueries.AppendLine("|---|---|:---:|---:|---:|:---:|---:|---|---|---|:---:|---|") | Out-Null

$idx = 1
foreach ($q in ($queries | Sort-Object { [int]$_.Impressions } -Descending)) {
    $cleanQuery = $q.Query -replace '\|', '\|'
    $target = $q.TargetUrl -replace 'https://dailycalchubs.com', ''
    $sbQueries.AppendLine("| $idx | $cleanQuery | $($q.Language) | $($q.Clicks) | $($q.Impressions) | $($q.CTR) | $([Math]::Round([double]$q.Position, 1)) | $($q.Intent) | $($q.Cluster) | $target | $($q.Confidence) | $($q.Treatment) |") | Out-Null
    $idx++
}

[System.IO.File]::WriteAllText("scratch/table_all_235_queries.md", $sbQueries.ToString(), [System.Text.Encoding]::UTF8)
Write-Output "Saved all 235 queries table to scratch/table_all_235_queries.md"

# GSC 107 pages table markdown
$sbGscPages = [System.Text.StringBuilder]::new()
$sbGscPages.AppendLine("| # | Top Pages (GSC Reported URL) | Clicks | Impressions | CTR | Position | Page Status | Inferred Intent & Topic |") | Out-Null
$sbGscPages.AppendLine("|---|---|---:|---:|:---:|---:|---|---|") | Out-Null

$pIdx = 1
foreach ($gp in ($gscPages | Sort-Object { [int]$_.Impressions } -Descending)) {
    $u = $gp.'Top pages'.Trim()
    $c = $gp.Clicks
    $i = $gp.Impressions
    $ctr = $gp.CTR
    $pos = [Math]::Round([double]$gp.Position, 1)

    $status = "Active Canonical"
    if ($u -match '\?') { $status = "Parameterized Variation" }
    elseif ($u -match '\.html$') { $status = "Legacy Flat .html" }
    elseif ($u -match '/12-month-cost/') { $status = "Legacy Path (Not in Repo)" }

    $shortUrl = $u -replace 'https://dailycalchubs.com', ''
    if ($shortUrl -eq "") { $shortUrl = "/" }

    $topic = "Institutional / Homepage"
    if ($u -match 'travel') { $topic = "Travel & Booking" }
    elseif ($u -match 'salary') { $topic = "Saudi Salary & EOSB" }
    elseif ($u -match 'iqama') { $topic = "Saudi Iqama & Labor Fees" }
    elseif ($u -match 'remittance') { $topic = "Saudi Remittance & FX" }
    elseif ($u -match 'sip') { $topic = "Shariah SIP & Wealth" }
    elseif ($u -match 'everyday') { $topic = "Everyday Tools" }
    elseif ($u -match 'prayer') { $topic = "Prayer Times & Azan" }

    $sbGscPages.AppendLine("| $pIdx | `$shortUrl` | $c | $i | $ctr | $pos | $status | $topic |") | Out-Null
    $pIdx++
}

[System.IO.File]::WriteAllText("scratch/table_all_107_gsc_pages.md", $sbGscPages.ToString(), [System.Text.Encoding]::UTF8)
Write-Output "Saved all 107 GSC pages table to scratch/table_all_107_gsc_pages.md"
