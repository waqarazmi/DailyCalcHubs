$file = 'saudi-remittance-calculator/remittance-fee/index.html'
$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $file), [System.Text.Encoding]::UTF8)

# Check VAT explanations
$vatMatches = [regex]::Matches($txt, '(?i).{0,50}(?:15%|vat|zatca).{0,70}')
Write-Output ("=== VAT EXCERPTS ===")
foreach ($m in $vatMatches | Select-Object -First 5) {
    Write-Output ($m.Value.Trim().Replace("`n", " ").Replace("`r", ""))
}

# Check calculator outputs
Write-Output ("=== CALCULATOR OUTPUTS & LABELS ===")
$labels = [regex]::Matches($txt, '(?s)<(?:div|span|td)[^>]*class=["''][^"'']*(?:result|fee|out|label|cost)[^"'']*["''][^>]*>.*?</(?:div|span|td)>')
foreach ($l in $labels | Select-Object -First 15) {
    $clean = $l.Value.Replace("`n", " ").Replace("`r", "").Trim()
    if ($clean.Length -lt 120 -and $clean -match '\w') {
        Write-Output ("  " + $clean)
    }
}
