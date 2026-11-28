$file = 'saudi-remittance-calculator/remittance-fee/index.html'
$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $file), [System.Text.Encoding]::UTF8)

# Find sections containing VAT in text (excluding header/nav)
$matches = [regex]::Matches($txt, '(?s)<section[^>]*>.*?</section>')
foreach ($s in $matches) {
    if ($s.Value -match '15%|VAT|ZATCA') {
        # print first 500 chars of section
        Write-Output ("=== SECTION FOUND ===")
        $clean = [regex]::Replace($s.Value, '<[^>]+>', ' ')
        $clean = [regex]::Replace($clean, '\s+', ' ')
        Write-Output ($clean.Substring(0, [Math]::Min(600, $clean.Length)))
    }
}
