$lines = [System.IO.File]::ReadAllLines("ar/contact/index.html")
for ($i = 1520; $i -lt [Math]::Min(1540, $lines.Length); $i++) {
    Write-Output "$($i + 1): $($lines[$i])"
}
