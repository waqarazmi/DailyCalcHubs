$bytes = [System.IO.File]::ReadAllBytes("mobile-nav.js")
$hasCR = $bytes -contains 13
Write-Host "Has CR: $hasCR"
