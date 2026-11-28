[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$gscDir = "c:\Users\HP\.gemini\antigravity\scratch\DailyCalcHubs_Live\scratch\gsc_export_20261109"
$queries = Import-Csv (Join-Path $gscDir "Queries.csv") -Encoding UTF8

Write-Output "=== 3 QUERIES WITH CLICKS ==="
foreach ($q in ($queries | Where-Object { [int]$_.Clicks -gt 0 })) {
    Write-Output "Query: '$($q.'Top queries')' | Clicks: $($q.Clicks) | Imp: $($q.Impressions) | Pos: $($q.Position)"
}

Write-Output "`n=== TOP 25 QUERIES BY IMPRESSIONS ==="
$top25 = $queries | Sort-Object { [int]$_.Impressions } -Descending | Select-Object -First 25
foreach ($q in $top25) {
    Write-Output "Query: '$($q.'Top queries')' | Clicks: $($q.Clicks) | Imp: $($q.Impressions) | Pos: $($q.Position)"
}
