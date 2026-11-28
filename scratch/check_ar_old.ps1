$out = git show e6aedc2~1:ar/about/index.html
$lines = $out -split "`r?`n"
for ($i = 0; $i -lt 50; $i++) {
    if ($lines[$i] -match '<title>') {
        Write-Output ("Line {0}: {1}" -f $i, $lines[$i])
    }
}
for ($i = 600; $i -lt 650; $i++) {
    if ($lines[$i] -match 'badge-pill|breadcrumbs-wrap|h1') {
        Write-Output ("Line {0}: {1}" -f $i, $lines[$i])
    }
}
