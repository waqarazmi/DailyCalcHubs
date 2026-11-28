$urls = @(
    @{
        Url = 'https://dailycalchubs.com/travel-booking-calculator/'
        ExpectedMeta = 'Plan travel costs in SAR with calculators for flights, hotel taxes, booking fees, trip budgets, and splitting group expenses.'
        ExpectedTitle = 'Travel & Booking Calculator — Saudi & International Trip Cost Planner'
        ExpectedH1 = 'Travel & Booking Calculator'
    },
    @{
        Url = 'https://dailycalchubs.com/saudi-salary-calculator/salary-increment/'
        ExpectedMeta = 'Simulate percentage or fixed-SAR salary increases in Saudi Arabia. Estimate new take-home pay, GOSI contributory wage, and five-year EOSB impact.'
        ExpectedTitle = 'Saudi Salary Increment Calculator | Percentage & Fixed Raise Simulator'
        ExpectedH1 = 'Saudi Salary Increment & Raise Calculator'
    },
    @{
        Url = 'https://dailycalchubs.com/saudi-remittance-calculator/remittance-fee/'
        ExpectedMeta = 'Compare Saudi remittance fees and exchange-rate margins across STC Pay, UrPay, and banks. See how 15% VAT applies to service fees, not the remitted principal.'
        ExpectedTitle = 'Saudi Remittance Fee Calculator 2026: Transfer Charges & 15% VAT'
        ExpectedH1 = 'Saudi Remittance Fee Calculator'
    }
)

Write-Output "=== LIVE PRODUCTION VERIFICATION ==="
$cacheBuster = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
$allLiveOk = $true

foreach ($u in $urls) {
    $fetchUrl = $u.Url + "?_cb=" + $cacheBuster
    Write-Output ("CHECKING: " + $u.Url)
    
    try {
        $response = Invoke-WebRequest -Uri $fetchUrl -UseBasicParsing -Headers @{ "Cache-Control" = "no-cache"; "Pragma" = "no-cache" }
        Write-Output ("  HTTP Status: " + $response.StatusCode)
        $html = $response.Content

        # Check meta description
        $metaMatch = [regex]::Matches($html, '<meta\s+name=["'']description["'']\s+content=["''](.*?)["'']', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
        Write-Output ("  Meta count: " + $metaMatch.Count)
        if ($metaMatch.Count -gt 0) {
            $liveMeta = $metaMatch[0].Groups[1].Value
            $metaMatches = ($liveMeta -eq $u.ExpectedMeta)
            Write-Output ("  Meta matches approved text: " + $metaMatches)
            if (-not $metaMatches) {
                Write-Output ("    Live found:     " + $liveMeta)
                Write-Output ("    Expected text:  " + $u.ExpectedMeta)
                $allLiveOk = $false
            }
        } else {
            Write-Output "  FAIL: No meta description found!"
            $allLiveOk = $false
        }

        # Check title
        $titleMatch = [regex]::Match($html, '<title>(.*?)</title>')
        $titleMatches = ($titleMatch.Groups[1].Value.Trim() -eq $u.ExpectedTitle)
        Write-Output ("  Title intact: " + $titleMatches + " (" + $titleMatch.Groups[1].Value.Trim() + ")")

        # Check H1
        $h1Match = [regex]::Match($html, '<h1[^>]*>(.*?)</h1>')
        $cleanH1 = [System.Net.WebUtility]::HtmlDecode($h1Match.Groups[1].Value.Trim())
        $h1Matches = ($cleanH1 -eq $u.ExpectedH1)
        Write-Output ("  H1 intact: " + $h1Matches + " (" + $cleanH1 + ")")

        # Check canonical
        $canonMatch = [regex]::Match($html, '<link\s+rel=["'']canonical["'']\s+href=["''](.*?)["'']')
        $canonMatches = ($canonMatch.Groups[1].Value -eq $u.Url)
        Write-Output ("  Canonical intact: " + $canonMatches + " (" + $canonMatch.Groups[1].Value + ")")

    } catch {
        Write-Output ("  ERROR fetching URL: " + $_.Exception.Message)
        $allLiveOk = $false
    }

    Write-Output ""
}

Write-Output ("OVERALL LIVE STATUS: " + $(if ($allLiveOk) { "ALL LIVE PAGES VERIFIED 100%" } else { "PROPAGATION PENDING OR MISMATCH" }))
