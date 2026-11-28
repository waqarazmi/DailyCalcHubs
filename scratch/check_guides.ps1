$gEn = Get-Content -Raw -Encoding UTF8 "guides/index.html"
$gAr = Get-Content -Raw -Encoding UTF8 "ar/guides/index.html"

Write-Output "EN Guides length: $($gEn.Length)"
Write-Output "AR Guides length: $($gAr.Length)"
if ($gEn -match '<title>(.*?)</title>') { Write-Output "EN Guides Title: $($matches[1])" }
if ($gAr -match '<title>(.*?)</title>') { Write-Output "AR Guides Title: $($matches[1])" }
