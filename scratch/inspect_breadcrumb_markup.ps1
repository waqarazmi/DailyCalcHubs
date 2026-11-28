$sampleFiles = @(
    "about/index.html",
    "contact/index.html",
    "disclaimer/index.html",
    "privacy-policy/index.html",
    "terms/index.html",
    "saudi-remittance-calculator/index.html",
    "saudi-remittance-calculator/sar-to-inr/index.html",
    "saudi-salary-calculator/index.html",
    "saudi-salary-calculator/eosb/index.html",
    "saudi-iqama-calculator/index.html",
    "saudi-iqama-calculator/dependent-fee/index.html",
    "everyday-smart-calculator/index.html",
    "everyday-smart-calculator/bmi-calculator/index.html",
    "shariah-sip-calculator/index.html",
    "shariah-sip-calculator/sip-calculator/index.html",
    "travel-booking-calculator/index.html",
    "travel-booking-calculator/flight-cost/index.html",
    "prayer-times/index.html",
    "ar/about/index.html",
    "ar/contact/index.html",
    "ar/saudi-remittance-calculator/index.html",
    "ar/saudi-remittance-calculator/sar-to-inr/index.html"
)

foreach ($f in $sampleFiles) {
    Write-Output "==================== $f ===================="
    $content = Get-Content -Raw -Encoding UTF8 $f
    # Search for breadcrumb or breadcrumbs in markup
    if ($content -match '(?si)(<(nav|div)[^>]*(breadcrumb|breadcrumbs)[^>]*>.*?</\2>)') {
        Write-Output $matches[1]
    } else {
        # Check if any breadcrumb-like element exists
        if ($content -match '(?si)(<div class="[^"]*bread[^"]*"[^>]*>.*?</div>)') {
            Write-Output "Alternate match: $($matches[1])"
        } else {
            Write-Output "NO BREADCRUMB FOUND"
        }
    }
}
