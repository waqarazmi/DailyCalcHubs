[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$html = [System.IO.File]::ReadAllText("saudi-remittance-calculator/sar-to-inr/index.html", [System.Text.Encoding]::UTF8)

Write-Output "=== SAR TO INR PAGE INSPECTION ==="

# Check rate display, timestamp, live claims
if ($html -match 'id=["'']liveRate["'']|class=["'']live-rate["'']|rate-badge|last-updated|timestamp') {
    Write-Output "Rate element / timestamp mentions found in code"
}

# Check provider comparison table/cards
$providers = @("STC Pay", "Urpay", "Tahweel Al Rajhi", "ENBD", "Western Union", "MoneyGram", "Telemoney")
foreach ($p in $providers) {
    if ($html.Contains($p)) {
        Write-Output "  Provider found in HTML: $p"
    } else {
        Write-Output "  Provider NOT in HTML: $p"
    }
}

# Check how rate is updated in script
if ($html -match 'const\s+DEFAULT_RATE|const\s+SAR_TO_INR|fxRates|exchangeRate') {
    Write-Output "Rate variable pattern found"
}
