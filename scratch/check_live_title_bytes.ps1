$resp = Invoke-WebRequest -Uri 'https://dailycalchubs.com/travel-booking-calculator/' -UseBasicParsing
$html = [System.Text.Encoding]::UTF8.GetString($resp.RawContentStream.ToArray())
$m = [regex]::Match($html, '<title>(.*?)</title>')
Write-Output ("Live raw title: " + $m.Groups[1].Value)
Write-Output ("Live title bytes: " + ([System.Text.Encoding]::UTF8.GetBytes($m.Groups[1].Value) -join ','))

$local = [System.IO.File]::ReadAllText((Join-Path (Get-Location) 'travel-booking-calculator/index.html'), [System.Text.Encoding]::UTF8)
$mLocal = [regex]::Match($local, '<title>(.*?)</title>')
Write-Output ("Local raw title: " + $mLocal.Groups[1].Value)
Write-Output ("Local title bytes: " + ([System.Text.Encoding]::UTF8.GetBytes($mLocal.Groups[1].Value) -join ','))

Write-Output ("Titles identical: " + ($m.Groups[1].Value -eq $mLocal.Groups[1].Value))
