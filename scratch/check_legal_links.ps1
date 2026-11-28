$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) 'saudi-salary-calculator/index.html'), [System.Text.Encoding]::UTF8)
$m = [regex]::Match($txt, '(?s)<div class="footer-legal-links".*?</div>')
Write-Output $m.Value
