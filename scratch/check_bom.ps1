$bytes = [System.IO.File]::ReadAllBytes('saudi-remittance-calculator\remittance-fee\index.html')
if ($bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
    Write-Output "UTF-8 with BOM"
} else {
    Write-Output "UTF-8 without BOM"
}
