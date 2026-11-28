$bytes = [System.IO.File]::ReadAllBytes("theme.css")
if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
    $cleanBytes = New-Object byte[] ($bytes.Length - 3)
    [System.Array]::Copy($bytes, 3, $cleanBytes, 0, $cleanBytes.Length)
    [System.IO.File]::WriteAllBytes("theme.css", $cleanBytes)
    Write-Output "BOM stripped successfully."
} else {
    Write-Output "No BOM found."
}
