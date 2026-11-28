$lines = [System.IO.File]::ReadAllLines('scratch/live_production_verify_nav_correction.ps1')
for ($i = 330; $i -lt 410; $i++) {
    Write-Output $lines[$i]
}
