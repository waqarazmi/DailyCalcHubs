$filePath = (Resolve-Path "ar/contact/index.html").Path
$lines = [System.IO.File]::ReadAllLines($filePath, [System.Text.Encoding]::UTF8)
for ($i = 1457; $i -lt 1515; $i++) {
    Write-Host "$i : $($lines[$i])"
}
