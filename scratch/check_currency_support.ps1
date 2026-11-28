$children = @(
    'travel-booking-calculator/flight-cost/index.html',
    'travel-booking-calculator/hotel-cost/index.html',
    'travel-booking-calculator/booking-cost/index.html',
    'travel-booking-calculator/expense-split/index.html',
    'travel-booking-calculator/travel-budget/index.html'
)

foreach ($c in $children) {
    $txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $c), [System.Text.Encoding]::UTF8)
    $currSelect = [regex]::Matches($txt, '<select[^>]*currency[^>]*>.*?</select>', [System.Text.RegularExpressions.RegexOptions]::Singleline)
    [Console]::WriteLine("FILE: {0}", $c)
    [Console]::WriteLine("  Currency selectors found: {0}", $currSelect.Count)
    if ($currSelect.Count -gt 0) {
        [Console]::WriteLine("  Select HTML: {0}", $currSelect[0].Value.Replace("`n", " ").Replace("`r", ""))
    }
}
