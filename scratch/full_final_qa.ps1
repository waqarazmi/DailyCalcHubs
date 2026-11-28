$checks = @(
    @{
        Path = 'travel-booking-calculator/index.html'
        ApprovedText = 'Plan travel costs in SAR with calculators for flights, hotel taxes, booking fees, trip budgets, and splitting group expenses.'
    },
    @{
        Path = 'saudi-salary-calculator/salary-increment/index.html'
        ApprovedText = 'Simulate percentage or fixed-SAR salary increases in Saudi Arabia. Estimate new take-home pay, GOSI contributory wage, and five-year EOSB impact.'
    },
    @{
        Path = 'saudi-remittance-calculator/remittance-fee/index.html'
        ApprovedText = 'Compare Saudi remittance fees and exchange-rate margins across STC Pay, UrPay, and banks. See how 15% VAT applies to service fees, not the remitted principal.'
    }
)

Write-Output "=== COMPREHENSIVE QA REPORT ==="
$passedAll = $true

foreach ($c in $checks) {
    $fullPath = Join-Path (Get-Location) $c.Path
    $bytes = [System.IO.File]::ReadAllBytes($fullPath)
    $text = [System.IO.File]::ReadAllText($fullPath, [System.Text.Encoding]::UTF8)

    Write-Output ("FILE: " + $c.Path)
    
    # 1. Check exact meta description count
    $matches = [regex]::Matches($text, '<meta\s+name=["'']description["'']\s+content=["''](.*?)["'']', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    Write-Output ("  Meta description count: " + $matches.Count)
    if ($matches.Count -ne 1) {
        Write-Output "  FAIL: More or less than 1 meta description tag!"
        $passedAll = $false
    }

    # 2. Check exact content string match
    $actualContent = $matches[0].Groups[1].Value
    $textMatch = ($actualContent -eq $c.ApprovedText)
    Write-Output ("  Content matches approved text: " + $textMatch)
    if (-not $textMatch) {
        Write-Output ("  FAIL: Expected: " + $c.ApprovedText)
        Write-Output ("        Found:    " + $actualContent)
        $passedAll = $false
    }

    # 3. Check for malformed tag (ensure closing > is clean)
    $fullTag = $matches[0].Value
    $tagClosed = $text.Contains($fullTag + ">")
    Write-Output ("  Tag cleanly closed: " + $tagClosed)
    if (-not $tagClosed) {
        Write-Output "  FAIL: Tag malformed or unclosed!"
        $passedAll = $false
    }

    # 4. Check that title and h1 and canonical exist
    $hasTitle = $text -match '<title>.*?</title>'
    $hasH1 = $text -match '<h1[^>]*>.*?</h1>'
    $hasCanonical = $text -match '<link\s+rel=["'']canonical["'']\s+href='
    Write-Output ("  Has intact title: $hasTitle | Has intact H1: $hasH1 | Has intact canonical: $hasCanonical")
    if (-not ($hasTitle -and $hasH1 -and $hasCanonical)) {
        Write-Output "  FAIL: Header tags damaged!"
        $passedAll = $false
    }

    Write-Output ""
}

# 5. Git diff file check
$diffFiles = git diff --name-only
Write-Output ("Modified files in Git: " + ($diffFiles -join ', '))
$fileCountOk = ($diffFiles.Count -eq 3)
Write-Output ("Exactly 3 files modified: " + $fileCountOk)
if (-not $fileCountOk) { $passedAll = $false }

# 6. Git diff stat check
$diffStat = git diff --shortstat
Write-Output ("Git shortstat: " + $diffStat)
$statOk = ($diffStat -match '3 files changed, 3 insertions\(\+\), 3 deletions\(-\)')
Write-Output ("Diff is strictly 3 insertions, 3 deletions: " + $statOk)
if (-not $statOk) { $passedAll = $false }

Write-Output ""
Write-Output ("FINAL QA RESULT: " + $(if ($passedAll) { "100% PASSED - ALL CHECKS VERIFIED" } else { "FAILED" }))
