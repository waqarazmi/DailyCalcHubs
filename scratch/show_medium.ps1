$pages = Get-Content "scratch/page_complete_seo_audit.json" -Raw -Encoding UTF8 | ConvertFrom-Json
Write-Output "=== MEDIUM PRIORITY OPPORTUNITY PAGES ==="
$pages | Where-Object { $_.Priority -match "MEDIUM-PRIORITY" } | Select-Object RelPath, Clicks, Impressions, CTR, Position | Format-Table -AutoSize
