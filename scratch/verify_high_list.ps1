$pages = Get-Content "scratch/page_complete_seo_audit.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$high = $pages | Where-Object { $_.Priority -match "^HIGH-PRIORITY" }
Write-Output "Count of High-Priority pages in JSON: $($high.Count)"
$high | Select-Object RelPath, Canonical, Clicks, Impressions, CTR, Position | Format-Table -AutoSize
