$file = 'saudi-salary-calculator/salary-increment/index.html'
$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $file), [System.Text.Encoding]::UTF8)
$modeSelect = [regex]::Match($txt, '(?s)<select[^>]*id=["'']incMode["''][^>]*>.*?</select>')
Write-Output ($modeSelect.Value)
