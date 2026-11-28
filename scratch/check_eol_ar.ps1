$bytes = [System.IO.File]::ReadAllBytes('ar/index.html')
$hasCR = $false
for ($i = 0; $i -lt [Math]::Min($bytes.Length, 1000); $i++) {
    if ($bytes[$i] -eq 13) { $hasCR = $true; break }
}
Write-Output "ar/index.html has CR (CRLF): $hasCR"
Write-Output "BOM: $(($bytes[0] -eq 0xEF) -and ($bytes[1] -eq 0xBB) -and ($bytes[2] -eq 0xBF))"
