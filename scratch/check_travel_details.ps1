$hubPath = 'travel-booking-calculator/index.html'
$hub = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $hubPath), [System.Text.Encoding]::UTF8)

# Check for ads, currencies, and features
[Console]::WriteLine("=== TRAVEL HUB AUDIT ===")
[Console]::WriteLine("Contains 'ad-free' or 'ads' in text: {0}", ($hub -match 'ad-free|no ads|zero ads'))
[Console]::WriteLine("Contains currency selectors / mentions: {0}", ($hub -match 'currency|SAR|USD|EUR'))

$children = @(
    'travel-booking-calculator/flight-cost/index.html',
    'travel-booking-calculator/hotel-tax/index.html',
    'travel-booking-calculator/booking-fee/index.html',
    'travel-booking-calculator/expense-split/index.html',
    'travel-booking-calculator/travel-budget/index.html'
)

foreach ($c in $children) {
    if (Test-Path $c) {
        $txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $c), [System.Text.Encoding]::UTF8)
        $hasCurrency = $txt -match 'currency|currency-select|<select[^>]*currency'
        $currencies = [regex]::Matches($txt, 'SAR|USD|EUR|GBP|INR|AED') | ForEach-Object { $_.Value } | Select-Object -Unique
        $hasAds = $txt -match 'adsbygoogle|ad-container|advertisement'
        [Console]::WriteLine("CHILD: {0}", $c)
        [Console]::WriteLine("  Has Ads: {0}", $hasAds)
        [Console]::WriteLine("  Has Currency Selector/Logic: {0}", $hasCurrency)
        [Console]::WriteLine("  Currencies Mentioned: {0}", ($currencies -join ', '))
    } else {
        [Console]::WriteLine("CHILD NOT FOUND: {0}", $c)
    }
}
