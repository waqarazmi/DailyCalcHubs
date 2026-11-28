$files = @(
    @{
        Path = 'travel-booking-calculator/index.html'
        ExpectedBaseline = 'Plan and estimate your complete vacation costs with our free Travel & Booking Calculator suite. Calculate flights, hotel stays, booking fees, and group expense splits in SAR.'
        PageName = 'Travel Booking Calculator Hub'
    },
    @{
        Path = 'saudi-salary-calculator/salary-increment/index.html'
        ExpectedBaseline = 'Calculate salary increment impact in Saudi Arabia. Compute new gross wage, net take-home pay, annual raise total, and compound growth on End of Service Gratuity.'
        PageName = 'Saudi Salary Increment Calculator'
    },
    @{
        Path = 'saudi-remittance-calculator/remittance-fee/index.html'
        ExpectedBaseline = 'Calculate the true cost of sending money from Saudi Arabia: upfront service charges, 15% ZATCA VAT, and hidden exchange rate margin spreads across digital wallets and bank counters.'
        PageName = 'Saudi Remittance Fee Calculator'
    }
)

foreach ($f in $files) {
    $fullPath = Join-Path (Get-Location) $f.Path
    Write-Output ("=== CHECKING: " + $f.PageName + " ===")
    Write-Output ("Path: " + $f.Path)
    $exists = Test-Path $fullPath
    Write-Output ("Exists: $exists")
    if (-not $exists) {
        Write-Output "ERROR: File missing!"
        continue
    }

    $content = [System.IO.File]::ReadAllText($fullPath, [System.Text.Encoding]::UTF8)
    $metaMatches = [regex]::Matches($content, '<meta\s+name=["'']description["'']\s+content=["''](.*?)["'']', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    Write-Output ("Meta description count: " + $metaMatches.Count)
    if ($metaMatches.Count -ne 1) {
        Write-Output "ERROR: Multiple or zero meta description tags found!"
    }
    
    $foundContent = $metaMatches[0].Groups[1].Value
    Write-Output ("Current content: " + $foundContent)
    $matchesBaseline = ($foundContent -eq $f.ExpectedBaseline)
    Write-Output ("Matches expected baseline: $matchesBaseline")
    if (-not $matchesBaseline) {
        Write-Output "ERROR: Baseline mismatch!"
    }
    Write-Output ""
}
