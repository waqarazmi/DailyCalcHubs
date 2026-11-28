$file = 'saudi-remittance-calculator/remittance-fee/index.html'
$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $file), [System.Text.Encoding]::UTF8)

# Find paragraphs discussing VAT
$paras = [regex]::Matches($txt, '(?s)<p[^>]*>.*?(?:VAT|ZATCA|tax).*?</p>')
foreach ($p in $paras) {
    Write-Output ("PARAGRAPH: " + $p.Value.Replace("`n", " ").Replace("`r", "").Trim())
}
