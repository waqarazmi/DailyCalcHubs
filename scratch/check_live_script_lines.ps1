$lines = Get-Content "scratch/live_production_verify_nav_correction.ps1"
Write-Output "Lines count: $($lines.Count)"
for ($i = 0; $i -lt [Math]::Min(60, $lines.Count); $i++) {
    Write-Output "$($i+1): $($lines[$i])"
}
