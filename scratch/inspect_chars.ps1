$lines = [System.IO.File]::ReadAllLines('index.html')
for ($i = 2383; $i -le 2435; $i++) {
    Write-Output "$($i + 1): $($lines[$i])"
}
