$pages = @(
    "about/index.html",
    "contact/index.html",
    "disclaimer/index.html",
    "privacy-policy/index.html",
    "terms/index.html",
    "ar/about/index.html",
    "ar/contact/index.html",
    "ar/disclaimer/index.html",
    "ar/privacy-policy/index.html",
    "ar/terms/index.html"
)

foreach ($p in $pages) {
    Write-Output "================ $p ================"
    if (-not (Test-Path $p)) {
        Write-Output "FILE NOT FOUND"
        continue
    }
    $c = Get-Content -Raw -Encoding UTF8 $p
    if ($c -match '(?s)(<div[^>]*id="aboutUsDropdown"[^>]*>.*?</div>\s*</div>)') {
        Write-Output $matches[1]
    } else {
        Write-Output "NOT FOUND"
    }
}
