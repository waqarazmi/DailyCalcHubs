$children = @(
    'travel-booking-calculator/flight-cost/index.html',
    'travel-booking-calculator/hotel-cost/index.html',
    'travel-booking-calculator/booking-cost/index.html',
    'travel-booking-calculator/expense-split/index.html',
    'travel-booking-calculator/travel-budget/index.html'
)

foreach ($c in $children) {
    $txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $c), [System.Text.Encoding]::UTF8)
    $sar = ([regex]::Matches($txt, 'SAR')).Count
    $usd = ([regex]::Matches($txt, 'USD')).Count
    $currencyMentions = ([regex]::Matches($txt, 'currency')).Count
    Write-Output ("FILE: $c | SAR mentions: $sar | USD mentions: $usd | currency word: $currencyMentions")
}
