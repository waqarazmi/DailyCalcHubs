$lines = [System.IO.File]::ReadAllLines('about/index.html')
for ($i = 580; $i -lt 600; $i++) {
    Write-Output ("Line {0}: '{1}'" -f $i, $lines[$i])
}
