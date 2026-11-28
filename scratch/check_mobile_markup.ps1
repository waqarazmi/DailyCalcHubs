$files = @("contact/index.html", "about/index.html", "ar/contact/index.html", "ar/about/index.html", "saudi-remittance-calculator/index.html")
foreach ($f in $files) {
    Write-Output "========================================"
    Write-Output ("FILE: " + $f)
    $lines = Get-Content -Path $f -Encoding UTF8
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match 'data-cat="about"' -or $lines[$i] -match 'mobile-accordion-item.*about') {
            for ($j = [Math]::Max(0, $i - 2); $j -le [Math]::Min($lines.Count - 1, $i + 25); $j++) {
                Write-Output ("  [$($j+1)] " + $lines[$j])
            }
        }
    }
}
