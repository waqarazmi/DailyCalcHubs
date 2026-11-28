$lines = [System.IO.File]::ReadAllLines("theme.css")
for ($i = 6643; $i -le 6663; $i++) {
    Write-Output "$($i + 1): $($lines[$i])"
}
