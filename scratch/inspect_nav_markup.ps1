$files = @(
    "about/index.html",
    "ar/about/index.html",
    "contact/index.html",
    "ar/contact/index.html",
    "disclaimer/index.html",
    "ar/disclaimer/index.html"
)

foreach ($f in $files) {
    Write-Output "=== File: $f ==="
    $content = Get-Content -Raw -Encoding UTF8 $f
    if ($content -match '(?s)(<div class="category-dropdown" id="aboutUsDropdown">.*?</div>\s*</div>)') {
        Write-Output $matches[1]
    } else {
        Write-Output "NOT FOUND"
    }
}
