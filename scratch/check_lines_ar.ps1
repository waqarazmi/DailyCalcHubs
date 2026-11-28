$lines = [System.IO.File]::ReadAllLines('ar/index.html')
for ($i = 72; $i -le 92; $i++) {
    Write-Output "$($i + 1): $($lines[$i])"
}
