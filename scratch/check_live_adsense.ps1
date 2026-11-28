$resp = Invoke-WebRequest -Uri 'https://dailycalchubs.com/' -UseBasicParsing
$html = $resp.Content

# Check AdSense script and tags
$hasAdSenseScript = $html -match 'pagead2\.googlesyndication\.com/pagead/js/adsbygoogle\.js'
$adSlots = [regex]::Matches($html, '<ins[^>]*class=["''][^"'']*adsbygoogle[^"'']*["''][^>]*>.*?</ins>', [System.Text.RegularExpressions.RegexOptions]::Singleline)

Write-Output ("Live AdSense Script Present: " + $hasAdSenseScript)
Write-Output ("Live AdSense <ins> Slots Found: " + $adSlots.Count)

foreach ($slot in $adSlots) {
    Write-Output ("  SLOT: " + $slot.Value.Replace("`n", " ").Replace("`r", ""))
}

# Check if there are other calculators with ad slots
$calcResp = Invoke-WebRequest -Uri 'https://dailycalchubs.com/saudi-salary-calculator/eosb/' -UseBasicParsing
$calcSlots = [regex]::Matches($calcResp.Content, '<ins[^>]*class=["''][^"'']*adsbygoogle[^"'']*["''][^>]*>.*?</ins>', [System.Text.RegularExpressions.RegexOptions]::Singleline)
Write-Output ("EOSB Page AdSense <ins> Slots Found: " + $calcSlots.Count)
foreach ($slot in $calcSlots) {
    Write-Output ("  EOSB SLOT: " + $slot.Value.Replace("`n", " ").Replace("`r", ""))
}
