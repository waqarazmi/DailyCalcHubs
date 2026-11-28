[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$gscDir = "c:\Users\HP\.gemini\antigravity\scratch\DailyCalcHubs_Live\scratch\gsc_export_20261109"
$pages = Import-Csv (Join-Path $gscDir "Pages.csv") -Encoding UTF8

Write-Output "=== TOP 25 PAGES BY IMPRESSIONS ==="
$pages | Sort-Object { [int]$_.Impressions } -Descending | Select-Object -First 25 'Top pages', Clicks, Impressions, CTR, Position | Format-Table -AutoSize

Write-Output "`n=== TOP 25 PAGES BY CLICKS ==="
$pages | Sort-Object { [int]$_.Clicks } -Descending | Select-Object -First 25 'Top pages', Clicks, Impressions, CTR, Position | Format-Table -AutoSize
