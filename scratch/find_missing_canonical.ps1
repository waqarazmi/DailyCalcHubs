$pages = Get-Content "scratch/page_complete_seo_audit.json" -Raw -Encoding UTF8 | ConvertFrom-Json

Write-Output "Total items in page_complete_seo_audit.json: $($pages.Count)"

$protect = $pages | Where-Object { $_.Priority -match "^PROTECT" }
$high = $pages | Where-Object { $_.Priority -match "^HIGH-PRIORITY" }
$med = $pages | Where-Object { $_.Priority -match "^MEDIUM-PRIORITY" }
$insufficient = $pages | Where-Object { $_.Priority -match "^INSUFFICIENT" }
$noChange = $pages | Where-Object { $_.Priority -match "^NO CHANGE REQUIRED" }

Write-Output "Protect: $($protect.Count)"
Write-Output "High-Priority: $($high.Count)"
Write-Output "Medium-Priority: $($med.Count)"
Write-Output "Insufficient Data: $($insufficient.Count)"
Write-Output "No Change Required (404): $($noChange.Count)"

$sum = $protect.Count + $high.Count + $med.Count + $insufficient.Count + $noChange.Count
Write-Output "Sum of all categories: $sum"

# Let's inspect the Insufficient Data pages breakdown
$insufficientWithGsc = $pages | Where-Object { $_.Priority -eq "INSUFFICIENT DATA (< 20 impressions)" }
$insufficientNoGsc = $pages | Where-Object { $_.Priority -eq "INSUFFICIENT DATA" }
Write-Output "Insufficient (< 20 imp): $($insufficientWithGsc.Count)"
Write-Output "Insufficient (0 imp / No GSC data): $($insufficientNoGsc.Count)"
Write-Output "Sum of Insufficient: $($insufficientWithGsc.Count + $insufficientNoGsc.Count)"
