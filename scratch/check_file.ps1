$bytes = [System.IO.File]::ReadAllBytes("theme.css")
$hasCR = $false
foreach ($b in $bytes) {
    if ($b -eq 13) { $hasCR = $true; break }
}
Write-Output "Has CR (13): $hasCR"
