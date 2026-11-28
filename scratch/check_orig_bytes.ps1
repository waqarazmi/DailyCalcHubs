& git checkout saudi-salary-calculator/salary-increment/index.html
$origBytes = [System.IO.File]::ReadAllBytes((Join-Path (Get-Location) 'saudi-salary-calculator/salary-increment/index.html'))
Write-Output ("Original checkout first 10 bytes: " + ($origBytes[0..9] -join ','))
