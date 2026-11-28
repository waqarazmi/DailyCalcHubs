$files = @(
    'saudi-iqama-calculator/index.html',
    'everyday-smart-calculator/index.html',
    'shariah-sip-calculator/index.html',
    'travel-booking-calculator/index.html',
    'ar/saudi-iqama-calculator/index.html',
    'ar/everyday-smart-calculator/index.html',
    'ar/shariah-sip-calculator/index.html',
    'ar/travel-booking-calculator/index.html',
    'contact/index.html',
    'disclaimer/index.html',
    'privacy-policy/index.html',
    'terms/index.html',
    'ar/contact/index.html',
    'ar/disclaimer/index.html',
    'ar/privacy-policy/index.html',
    'ar/terms/index.html'
)

$results = foreach ($f in $files) {
    $bytes = [System.IO.File]::ReadAllBytes($f)
    $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
    $text = [System.IO.File]::ReadAllText($f)
    $hasCrlf = $text.Contains("`r`n")
    [PSCustomObject]@{
        File = $f
        HasBOM = $hasBom
        HasCRLF = $hasCrlf
        Length = $bytes.Length
    }
}

$results | Format-Table -AutoSize
