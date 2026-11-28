$urls = @(
    # 8 Category Hubs
    @{ Url = "https://dailycalchubs.com/saudi-iqama-calculator/"; Pattern = '<div class="breadcrumbs-bar">[\s\S]*?<a href="/">Home</a>[\s\S]*?<span class="current-crumb">Saudi Iqama Calculator</span>' },
    @{ Url = "https://dailycalchubs.com/everyday-smart-calculator/"; Pattern = '<div class="breadcrumbs-bar">[\s\S]*?<a href="/">Home</a>[\s\S]*?<span class="current-crumb">Everyday Smart Calculator</span>' },
    @{ Url = "https://dailycalchubs.com/shariah-sip-calculator/"; Pattern = '<div class="breadcrumbs-bar">[\s\S]*?<a href="/">Home</a>[\s\S]*?<span class="current-crumb">Shariah SIP Calculator</span>' },
    @{ Url = "https://dailycalchubs.com/travel-booking-calculator/"; Pattern = '<div class="breadcrumbs-bar">[\s\S]*?<a href="/">Home</a>[\s\S]*?<span class="current-crumb">Travel & Booking Calculator</span>' },
    @{ Url = "https://dailycalchubs.com/ar/saudi-iqama-calculator/"; Pattern = '<div class="breadcrumbs-bar">[\s\S]*?<a href="/ar/">[\s\S]*?</a>[\s\S]*?<span class="current-crumb">[\s\S]*?</span>' },
    @{ Url = "https://dailycalchubs.com/ar/everyday-smart-calculator/"; Pattern = '<div class="breadcrumbs-bar">[\s\S]*?<a href="/ar/">[\s\S]*?</a>[\s\S]*?<span class="current-crumb">[\s\S]*?</span>' },
    @{ Url = "https://dailycalchubs.com/ar/shariah-sip-calculator/"; Pattern = '<div class="breadcrumbs-bar">[\s\S]*?<a href="/ar/">[\s\S]*?</a>[\s\S]*?<span class="current-crumb">[\s\S]*?</span>' },
    @{ Url = "https://dailycalchubs.com/ar/travel-booking-calculator/"; Pattern = '<div class="breadcrumbs-bar">[\s\S]*?<a href="/ar/">[\s\S]*?</a>[\s\S]*?<span class="current-crumb">[\s\S]*?</span>' },
    # 8 Institutional Child Pages
    @{ Url = "https://dailycalchubs.com/contact/"; Pattern = '<div class="breadcrumbs-wrap">[\s\S]*?<a href="/">Home</a>[\s\S]*?<a href="/about/">About Us</a>[\s\S]*?Contact & Support' },
    @{ Url = "https://dailycalchubs.com/disclaimer/"; Pattern = '<div class="breadcrumbs-wrap">[\s\S]*?<a href="/">Home</a>[\s\S]*?<a href="/about/">About Us</a>[\s\S]*?Legal Disclaimer' },
    @{ Url = "https://dailycalchubs.com/privacy-policy/"; Pattern = '<div class="breadcrumbs-wrap">[\s\S]*?<a href="/">Home</a>[\s\S]*?<a href="/about/">About Us</a>[\s\S]*?Privacy Policy' },
    @{ Url = "https://dailycalchubs.com/terms/"; Pattern = '<div class="breadcrumbs-wrap">[\s\S]*?<a href="/">Home</a>[\s\S]*?<a href="/about/">About Us</a>[\s\S]*?Terms of Service' },
    @{ Url = "https://dailycalchubs.com/ar/contact/"; Pattern = '<div class="breadcrumbs-wrap">[\s\S]*?<a href="/ar/">[\s\S]*?</a>[\s\S]*?<a href="/ar/about/">[\s\S]*?</a>[\s\S]*?</span>' },
    @{ Url = "https://dailycalchubs.com/ar/disclaimer/"; Pattern = '<div class="breadcrumbs-wrap">[\s\S]*?<a href="/ar/">[\s\S]*?</a>[\s\S]*?<a href="/ar/about/">[\s\S]*?</a>[\s\S]*?</span>' },
    @{ Url = "https://dailycalchubs.com/ar/privacy-policy/"; Pattern = '<div class="breadcrumbs-wrap">[\s\S]*?<a href="/ar/">[\s\S]*?</a>[\s\S]*?<a href="/ar/about/">[\s\S]*?</a>[\s\S]*?</span>' },
    @{ Url = "https://dailycalchubs.com/ar/terms/"; Pattern = '<div class="breadcrumbs-wrap">[\s\S]*?<a href="/ar/">[\s\S]*?</a>[\s\S]*?<a href="/ar/about/">[\s\S]*?</a>[\s\S]*?</span>' }
)

$results = @()
foreach ($item in $urls) {
    try {
        $resp = Invoke-WebRequest -Uri ($item.Url + "?t=" + [System.Guid]::NewGuid().ToString("N")) -UseBasicParsing -Headers @{ "Cache-Control" = "no-cache" }
        $matched = $resp.Content -match $item.Pattern
        $results += [PSCustomObject]@{
            Url = $item.Url
            StatusCode = $resp.StatusCode
            MatchedPattern = $matched
        }
        Write-Output ("Live check: " + $item.Url + " -> StatusCode: " + $resp.StatusCode + ", Matched: " + $matched)
    } catch {
        Write-Output ("Error checking: " + $item.Url + " -> " + $_.Exception.Message)
    }
}
$allPass = ($results | Where-Object { -not $_.MatchedPattern }).Count -eq 0
Write-Output ("ALL 16 LIVE PASS: " + $allPass)
