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

$out = @()
foreach ($f in $files) {
    $bytes = [System.IO.File]::ReadAllBytes($f)
    $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
    $crlf = 0
    $loneLf = 0
    for ($i = 0; $i -lt $bytes.Length; $i++) {
        if ($bytes[$i] -eq 13 -and ($i + 1 -lt $bytes.Length) -and $bytes[$i+1] -eq 10) {
            $crlf++
            $i++
        } elseif ($bytes[$i] -eq 10) {
            $loneLf++
        }
    }
    $out += [PSCustomObject]@{
        File = $f
        BOM = $hasBom
        CRLF = $crlf
        LoneLF = $loneLf
    }
}
$out | Format-Table -AutoSize
