$targetFiles = @(
    "navigation-data.json",
    "mobile-nav.js",
    "theme.css",
    "about/index.html",
    "ar/about/index.html",
    "contact/index.html",
    "ar/contact/index.html",
    "disclaimer/index.html",
    "ar/disclaimer/index.html",
    "privacy-policy/index.html",
    "ar/privacy-policy/index.html",
    "terms/index.html",
    "ar/terms/index.html"
)

foreach ($f in $targetFiles) {
    if (Test-Path $f) {
        $bytes = [System.IO.File]::ReadAllBytes($f)
        $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
        $text = [System.Text.Encoding]::UTF8.GetString($bytes)
        $crlfCount = ([regex]::Matches($text, "`r`n")).Count
        $lfCount = ([regex]::Matches($text, "[^\r]`n")).Count
        Write-Output "$f : BOM=$hasBom, CRLF=$crlfCount, LF=$lfCount, TotalBytes=$($bytes.Length)"
    } else {
        Write-Output "$f : NOT FOUND"
    }
}
