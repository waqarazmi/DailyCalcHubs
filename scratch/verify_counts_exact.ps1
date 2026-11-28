$pages = Get-Content "scratch/page_complete_seo_audit.json" -Raw -Encoding UTF8 | ConvertFrom-Json

$protect = @($pages | Where-Object { $_.Priority -match "^PROTECT" })
$high = @($pages | Where-Object { $_.Priority -match "^HIGH-PRIORITY" })
$med = @($pages | Where-Object { $_.Priority -match "^MEDIUM-PRIORITY" })
$insufficient = @($pages | Where-Object { $_.Priority -match "^INSUFFICIENT" })
$noChange = @($pages | Where-Object { $_.Priority -match "^NO CHANGE REQUIRED" })

Write-Output "Protect: $($protect.Count)"
Write-Output "High-Priority: $($high.Count)"
Write-Output "Medium-Priority: $($med.Count)"
Write-Output "Insufficient Data: $($insufficient.Count)"
Write-Output "No Change Required (404): $($noChange.Count)"

$totalCanonical = $protect.Count + $high.Count + $med.Count + $insufficient.Count
Write-Output "Total Canonical Classifications: $totalCanonical"
Write-Output "Total Tracked Inventory: $($totalCanonical + $noChange.Count)"

Write-Output "`nDetails of Insufficient Data (< 20 imp):"
$sub1 = @($pages | Where-Object { $_.Priority -eq "INSUFFICIENT DATA (< 20 impressions)" })
Write-Output "Count: $($sub1.Count)"

Write-Output "Details of Insufficient Data (No GSC Data / 0 imp):"
$sub2 = @($pages | Where-Object { $_.Priority -eq "INSUFFICIENT DATA" })
Write-Output "Count: $($sub2.Count)"
