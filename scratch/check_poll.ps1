$lines = [System.IO.File]::ReadAllLines('scratch/poll_hub_deployment.ps1')
for ($i = 0; $i -lt $lines.Length; $i++) {
    Write-Output $lines[$i]
}
