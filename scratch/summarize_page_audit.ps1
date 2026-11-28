$pages = Get-Content "scratch/page_complete_seo_audit.json" -Raw -Encoding UTF8 | ConvertFrom-Json

Write-Output "Total pages: $($pages.Count)"

Write-Output "`n=== GSC STATUS SUMMARY ==="
$pages | Group-Object GscStatus | Select-Object Name, Count | Format-Table -AutoSize

Write-Output "`n=== PRIORITY SUMMARY ==="
$pages | Group-Object Priority | Select-Object Name, Count | Format-Table -AutoSize

Write-Output "`n=== PROTECTED PAGES ==="
$pages | Where-Object { $_.Priority -match "PROTECT" } | Select-Object RelPath, Clicks, Impressions, CTR, Position | Format-Table -AutoSize

Write-Output "`n=== HIGH PRIORITY INVESTIGATION PAGES ==="
$pages | Where-Object { $_.Priority -match "HIGH-PRIORITY" } | Select-Object RelPath, Clicks, Impressions, CTR, Position | Format-Table -AutoSize
