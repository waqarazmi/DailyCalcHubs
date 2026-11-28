$lines = [System.IO.File]::ReadAllLines('scratch/live_production_verify_hub.ps1')
for ($i = 0; $i -lt 50; $i++) {
    Write-Output $lines[$i]
}
