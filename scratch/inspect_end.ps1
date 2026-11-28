$lines = [System.IO.File]::ReadAllLines('navigation-data.json')
for ($i = $lines.Length - 5; $i -lt $lines.Length; $i++) {
    Write-Output ("Line {0}: [{1}]" -f ($i + 1), $lines[$i])
}
