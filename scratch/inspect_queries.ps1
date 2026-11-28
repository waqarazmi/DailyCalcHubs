$gscDir = "c:\Users\HP\.gemini\antigravity\scratch\DailyCalcHubs_Live\scratch\gsc_export_20261109"
$queries = Import-Csv (Join-Path $gscDir "Queries.csv") -Encoding UTF8

Write-Output "Total queries: $($queries.Count)"

# Top 20 by impressions
Write-Output "`n=== TOP 20 QUERIES BY IMPRESSIONS ==="
$queries | Sort-Object { [int]$_.Impressions } -Descending | Select-Object -First 20 'Top queries', Clicks, Impressions, CTR, Position | Format-Table -AutoSize

# Top queries by clicks
Write-Output "`n=== QUERIES WITH CLICKS > 0 ==="
$queries | Where-Object { [int]$_.Clicks -gt 0 } | Format-Table 'Top queries', Clicks, Impressions, CTR, Position -AutoSize
