$lines = [System.IO.File]::ReadAllLines('ar/about/index.html')
for ($i = 0; $i -lt 50; $i++) {
    if ($lines[$i] -match '<title>') {
        Write-Output ("Line {0}: {1}" -f $i, $lines[$i])
    }
}
for ($i = 720; $i -lt 780; $i++) {
    if ($lines[$i] -match 'badge-pill|breadcrumbs-wrap|h1') {
        Write-Output ("Line {0}: {1}" -f $i, $lines[$i])
    }
}
