$urls = @(
    @{
        Url = 'https://dailycalchubs.com/travel-booking-calculator/'
        ExpectedMeta = 'Plan travel costs in SAR with calculators for flights, hotel taxes, booking fees, trip budgets, and splitting group expenses.'
    },
    @{
        Url = 'https://dailycalchubs.com/saudi-salary-calculator/salary-increment/'
        ExpectedMeta = 'Simulate percentage or fixed-SAR salary increases in Saudi Arabia. Estimate new take-home pay, GOSI contributory wage, and five-year EOSB impact.'
    },
    @{
        Url = 'https://dailycalchubs.com/saudi-remittance-calculator/remittance-fee/'
        ExpectedMeta = 'Compare Saudi remittance fees and exchange-rate margins across STC Pay, UrPay, and banks. See how 15% VAT applies to service fees, not the remitted principal.'
    }
)

$maxAttempts = 12
$attempt = 0
$deployed = $false

while ($attempt -lt $maxAttempts -and -not $deployed) {
    $attempt++
    Start-Sleep -Seconds 10
    $cacheBuster = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $allMatch = $true

    foreach ($u in $urls) {
        $fetchUrl = $u.Url + "?_deployCheck=" + $cacheBuster
        try {
            $resp = Invoke-WebRequest -Uri $fetchUrl -UseBasicParsing -Headers @{ "Cache-Control" = "no-cache"; "Pragma" = "no-cache" }
            $html = $resp.Content
            $metaMatch = [regex]::Match($html, '<meta\s+name=["'']description["'']\s+content=["''](.*?)["'']', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
            if ($metaMatch.Success) {
                if ($metaMatch.Groups[1].Value -ne $u.ExpectedMeta) {
                    $allMatch = $false
                }
            } else {
                $allMatch = $false
            }
        } catch {
            $allMatch = $false
        }
    }

    Write-Output ("Attempt " + $attempt + " (elapsed ~" + ($attempt * 10) + "s): All live meta matched = " + $allMatch)
    if ($allMatch) {
        $deployed = $true
        break
    }
}

if ($deployed) {
    Write-Output "DEPLOYMENT CONFIRMED LIVE!"
} else {
    Write-Output "DEPLOYMENT STILL PENDING AFTER " + ($attempt * 10) + "s"
}
