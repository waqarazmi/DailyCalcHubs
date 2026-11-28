$lines = Get-Content "scratch/run_local_nav_correction_qa.ps1"
Write-Output "Lines count: $($lines.Count)"
for ($i = 50; $i -lt [Math]::Min(120, $lines.Count); $i++) {
    Write-Output "$($i+1): $($lines[$i])"
}
