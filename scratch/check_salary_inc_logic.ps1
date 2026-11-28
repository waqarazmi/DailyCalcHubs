$file = 'saudi-salary-calculator/salary-increment/index.html'
$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $file), [System.Text.Encoding]::UTF8)

# Check for percentage mode and fixed raise mode
$hasPercentage = $txt -match 'percentage|increment-pct|percent'
$hasFixed = $txt -match 'fixed|increment-flat|flat-rate|lump-sum'
$hasGOSI = $txt -match 'gosi|GOSI'
$hasEOSB = $txt -match 'eosb|EOSB|end of service|gratuity'
$hasNetSalary = $txt -match 'net|take-home|gross'

Write-Output ("Salary Increment Analysis:")
Write-Output ("  Has percentage mode: $hasPercentage")
Write-Output ("  Has fixed SAR raise mode: $hasFixed")
Write-Output ("  Has GOSI calculation: $hasGOSI")
Write-Output ("  Has EOSB projection: $hasEOSB")
Write-Output ("  Has Net Salary output: $hasNetSalary")

# Let's check output field IDs and labels in the HTML
$outputMatches = [regex]::Matches($txt, 'id=["''](res-[^"'']+|out-[^"'']+|new-[^"'']+)["'']')
foreach ($m in $outputMatches) {
    Write-Output ("  Output ID: " + $m.Groups[1].Value)
}
