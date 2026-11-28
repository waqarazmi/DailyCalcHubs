$bytes = [System.IO.File]::ReadAllBytes("theme.css")
Write-Host "Byte count: $($bytes.Length)"
$hasBOM = ($bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
Write-Host "Has UTF-8 BOM: $hasBOM"

$text = [System.IO.File]::ReadAllText("theme.css")
$hasCRLF = $text.Contains("`r`n")
$hasBareLF = $text.Replace("`r`n", "").Contains("`n")
Write-Host "Has CRLF: $hasCRLF"
Write-Host "Has Bare LF: $hasBareLF"
