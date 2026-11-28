$files = @("about\index.html", "ar\about\index.html", "navigation-data.json", "mobile-nav.js")
foreach ($f in $files) {
    $bytes = [System.IO.File]::ReadAllBytes($f)
    $hasBom = ($bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
    $text = [System.Text.Encoding]::UTF8.GetString($bytes)
    $hasCrLf = $text.Contains("`r`n")
    Write-Output "$f -> BOM: $hasBom, CRLF: $hasCrLf"
}
