$fullPath = Join-Path (Get-Location) 'travel-booking-calculator/index.html'
$content = [System.IO.File]::ReadAllText($fullPath, [System.Text.Encoding]::UTF8)
$titleMatch = [regex]::Match($content, '<title>(.*?)</title>')
$found = $titleMatch.Groups[1].Value

Write-Output ("Found:    " + $found)
Write-Output ("Found byte length: " + ([System.Text.Encoding]::UTF8.GetBytes($found) -join ','))

$expected = 'Travel & Booking Calculator — Saudi & International Trip Cost Planner'
Write-Output ("Expected: " + $expected)
Write-Output ("Expected byte length: " + ([System.Text.Encoding]::UTF8.GetBytes($expected) -join ','))
Write-Output ("Equal: " + ($found -eq $expected))
