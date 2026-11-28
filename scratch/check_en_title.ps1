$lines = [System.IO.File]::ReadAllLines('about/index.html')
for ($i = 0; $i -lt 30; $i++) {
    if ($lines[$i] -match '<title>') {
        Write-Output ("Line {0}: {1}" -f $i, $lines[$i])
    }
}
