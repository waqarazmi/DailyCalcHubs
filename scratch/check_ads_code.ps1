$fc = [System.IO.File]::ReadAllText((Join-Path (Get-Location) 'travel-booking-calculator/flight-cost/index.html'), [System.Text.Encoding]::UTF8)
$adMatches = [regex]::Matches($fc, '(?i).{0,30}(adsbygoogle|advertisement|ad-container|ad_unit).{0,30}')
[Console]::WriteLine("Ad matches count: {0}", $adMatches.Count)
foreach ($m in $adMatches) {
    [Console]::WriteLine("MATCH: {0}", $m.Value.Trim())
}
