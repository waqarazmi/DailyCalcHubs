$lines = Get-Content "scratch/run_local_nav_correction_qa.ps1"
for ($i = 120; $i -lt [Math]::Min(250, $lines.Count); $i++) {
    Write-Output "$($i+1): $($lines[$i])"
}
