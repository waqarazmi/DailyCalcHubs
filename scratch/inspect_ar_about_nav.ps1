$c = Get-Content -Raw -Encoding UTF8 "ar/about/index.html"
if ($c -match '(?s)(<div[^>]*id="aboutUsDropdown"[^>]*>.*?</div>\s*</div>)') {
    Write-Output $matches[1]
}
