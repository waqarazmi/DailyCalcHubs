$urls = @(
    "https://dailycalchubs.com/saudi-iqama-calculator/",
    "https://dailycalchubs.com/everyday-smart-calculator/",
    "https://dailycalchubs.com/shariah-sip-calculator/",
    "https://dailycalchubs.com/travel-booking-calculator/",
    "https://dailycalchubs.com/ar/saudi-iqama-calculator/",
    "https://dailycalchubs.com/ar/everyday-smart-calculator/",
    "https://dailycalchubs.com/ar/shariah-sip-calculator/",
    "https://dailycalchubs.com/ar/travel-booking-calculator/",
    "https://dailycalchubs.com/contact/",
    "https://dailycalchubs.com/disclaimer/",
    "https://dailycalchubs.com/privacy-policy/",
    "https://dailycalchubs.com/terms/",
    "https://dailycalchubs.com/ar/contact/",
    "https://dailycalchubs.com/ar/disclaimer/",
    "https://dailycalchubs.com/ar/privacy-policy/",
    "https://dailycalchubs.com/ar/terms/"
)

foreach ($u in $urls) {
    $resp = Invoke-WebRequest -Uri ($u + "?nocache=" + [System.Guid]::NewGuid().ToString("N")) -UseBasicParsing
    Write-Output "=================================================="
    Write-Output ("URL: " + $u)
    if ($resp.Content -match '(?s)(<!-- Breadcrumbs -->.*?)(?=<!-- Hero|<header|<main|<section class="hero|<div class="container legal-container|<div class="about-hero)') {
        Write-Output $matches[1].Trim()
    } else {
        Write-Output "NO MATCH FOR BREADCRUMB PATTERN"
    }
}
