$tests = @(
    @{
        Path = 'travel-booking-calculator/index.html'
        ExpectedNew = 'Plan travel costs in SAR with calculators for flights, hotel taxes, booking fees, trip budgets, and splitting group expenses.'
        ExpectedTitle = 'Travel & Booking Calculator — Saudi & International Trip Cost Planner'
        ExpectedH1 = 'Travel &amp; Booking Calculator'
        ExpectedCanonical = 'https://dailycalchubs.com/travel-booking-calculator/'
    },
    @{
        Path = 'saudi-salary-calculator/salary-increment/index.html'
        ExpectedNew = 'Simulate percentage or fixed-SAR salary increases in Saudi Arabia. Estimate new take-home pay, GOSI contributory wage, and five-year EOSB impact.'
        ExpectedTitle = 'Saudi Salary Increment Calculator | Percentage & Fixed Raise Simulator'
        ExpectedH1 = 'Saudi Salary Increment &amp; Raise Calculator'
        ExpectedCanonical = 'https://dailycalchubs.com/saudi-salary-calculator/salary-increment/'
    },
    @{
        Path = 'saudi-remittance-calculator/remittance-fee/index.html'
        ExpectedNew = 'Compare Saudi remittance fees and exchange-rate margins across STC Pay, UrPay, and banks. See how 15% VAT applies to service fees, not the remitted principal.'
        ExpectedTitle = 'Saudi Remittance Fee Calculator 2026: Transfer Charges & 15% VAT'
        ExpectedH1 = 'Saudi Remittance Fee Calculator'
        ExpectedCanonical = 'https://dailycalchubs.com/saudi-remittance-calculator/remittance-fee/'
    }
)

$allPassed = $true

foreach ($t in $tests) {
    $fullPath = Join-Path (Get-Location) $t.Path
    $content = [System.IO.File]::ReadAllText($fullPath, [System.Text.Encoding]::UTF8)

    Write-Output ("=== QA FOR: " + $t.Path + " ===")
    
    # Check meta description
    $metaMatches = [regex]::Matches($content, '<meta\s+name=["'']description["'']\s+content=["''](.*?)["'']', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    Write-Output ("  Meta description count: " + $metaMatches.Count)
    if ($metaMatches.Count -ne 1) {
        Write-Output "  FAIL: Meta description count is not 1!"
        $allPassed = $false
    } else {
        $val = $metaMatches[0].Groups[1].Value
        $match = ($val -eq $t.ExpectedNew)
        Write-Output ("  Meta description matches approved text: $match")
        if (-not $match) {
            Write-Output ("  FAIL: Expected: " + $t.ExpectedNew)
            Write-Output ("        Found:    " + $val)
            $allPassed = $false
        }
    }

    # Check title
    $titleMatch = [regex]::Match($content, '<title>(.*?)</title>')
    $titleOk = ($titleMatch.Groups[1].Value -eq $t.ExpectedTitle)
    Write-Output ("  Title unchanged: $titleOk (" + $titleMatch.Groups[1].Value + ")")
    if (-not $titleOk) { $allPassed = $false }

    # Check H1
    $h1Match = [regex]::Match($content, '<h1[^>]*>(.*?)</h1>')
    $h1Ok = ($h1Match.Groups[1].Value.Trim() -eq $t.ExpectedH1)
    Write-Output ("  H1 unchanged: $h1Ok (" + $h1Match.Groups[1].Value.Trim() + ")")
    if (-not $h1Ok) { $allPassed = $false }

    # Check Canonical
    $canonMatch = [regex]::Match($content, '<link\s+rel=["'']canonical["'']\s+href=["''](.*?)["'']')
    $canonOk = ($canonMatch.Groups[1].Value -eq $t.ExpectedCanonical)
    Write-Output ("  Canonical unchanged: $canonOk (" + $canonMatch.Groups[1].Value + ")")
    if (-not $canonOk) { $allPassed = $false }

    Write-Output ""
}

Write-Output ("OVERALL INTEGRITY STATUS: " + $(if ($allPassed) { "ALL TESTS PASSED" } else { "FAILURES DETECTED" }))
