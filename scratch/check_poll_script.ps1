$lines = Get-Content "scratch/poll_nav_correction.ps1"
for ($i = 0; $i -lt $lines.Count; $i++) {
    Write-Output "$($i+1): $($lines[$i])"
}
