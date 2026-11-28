$head = [System.IO.File]::ReadAllBytes((Join-Path (Get-Location) 'saudi-salary-calculator/salary-increment/index.html'))
Write-Output ("Current first 10 bytes: " + ($head[0..9] -join ','))

# Let's check git show HEAD raw bytes
$tempFile = Join-Path (Get-Location) 'scratch/head_raw.html'
& git show HEAD:saudi-salary-calculator/salary-increment/index.html > $tempFile
$headRaw = [System.IO.File]::ReadAllBytes($tempFile)
Write-Output ("Git show first 10 bytes: " + ($headRaw[0..9] -join ','))
