$lines = [System.IO.File]::ReadAllLines("ar/contact/index.html")
for ($i = 1466; $i -le 1493; $i++) {
    Write-Output "$($i + 1): $($lines[$i])"
}
