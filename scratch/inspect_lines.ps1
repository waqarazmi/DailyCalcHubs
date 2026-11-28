$lines = [System.IO.File]::ReadAllLines('navigation-data.json')
for ($i = 548; $i -lt 555; $i++) {
    Write-Output ("Line {0}: [{1}]" -f ($i + 1), $lines[$i])
}
