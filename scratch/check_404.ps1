$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) '404.html'), [System.Text.Encoding]::UTF8)
$hasGtag = $txt -match 'gtag'
$hasAdSense = $txt -match 'adsbygoogle'
Write-Output "404.html has gtag: $hasGtag | has adsbygoogle: $hasAdSense"
