$hub = [System.IO.File]::ReadAllText((Join-Path (Get-Location) 'travel-booking-calculator/index.html'), [System.Text.Encoding]::UTF8)
$hasAdSense = $hub -match 'adsbygoogle'
[Console]::WriteLine("Hub has AdSense: {0}", $hasAdSense)
