$file = 'saudi-salary-calculator/salary-increment/index.html'
$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $file), [System.Text.Encoding]::UTF8)
$box = [regex]::Match($txt, '(?s)<div class="result-summary-box">.*?</div>\s*</div>\s*</div>')
Write-Output ($box.Value)
