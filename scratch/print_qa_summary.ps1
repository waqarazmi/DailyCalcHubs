$data = Get-Content -Raw -Encoding utf8 "scratch/qa_suite_results.json" | ConvertFrom-Json
$darkHub = $data.dynamicPages | Where-Object { $_.Page -eq 'EN Hub' -and $_.Mode -eq 'dark' -and $_.Viewport -eq 'desktop' }
Write-Output "=== EN HUB DARK MODE (DESKTOP) PROVIDERS ==="
foreach ($p in $darkHub.Providers) {
    Write-Output "  $($p.name): Text='$($p.text)' | Color=$($p.color) | Bg=$($p.effectiveBg) | Contrast=$($p.contrastRatio):1 | PassesAA=$($p.passesAA)"
}

$darkArHub = $data.dynamicPages | Where-Object { $_.Page -eq 'AR Hub' -and $_.Mode -eq 'dark' -and $_.Viewport -eq 'desktop' }
Write-Output "`n=== AR HUB DARK MODE (DESKTOP) PROVIDERS ==="
foreach ($p in $darkArHub.Providers) {
    Write-Output "  $($p.name): Text='$($p.text)' | Color=$($p.color) | Bg=$($p.effectiveBg) | Contrast=$($p.contrastRatio):1 | PassesAA=$($p.passesAA)"
}

$mobHub = $data.dynamicPages | Where-Object { $_.Page -eq 'EN Hub' -and $_.Mode -eq 'dark' -and $_.Viewport -eq 'mobile' }
Write-Output "`n=== EN HUB DARK MODE (MOBILE) PROVIDERS ==="
foreach ($p in $mobHub.Providers) {
    Write-Output "  $($p.name): Label=$($p.beforeLabel) ($($p.beforeColor)) | Value='$($p.text)' ($($p.color)) | Contrast=$($p.contrastRatio):1"
}
