param(
    [string]$gscDir = "c:\Users\HP\.gemini\antigravity\scratch\DailyCalcHubs_Live\scratch\gsc_export_20261109"
)
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$patterns = Get-Content "scratch/keyword_patterns.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$queriesCsv = Import-Csv (Join-Path $gscDir "Queries.csv") -Encoding UTF8

function Matches-Any($text, $termList) {
    if (-not $termList) { return $false }
    $lower = $text.ToLower()
    foreach ($term in $termList) {
        if ($lower.Contains($term.ToLower())) {
            return $true
        }
    }
    return $false
}

$analyzedQueries = @()

foreach ($row in $queriesCsv) {
    $q = $row.'Top queries'.Trim()
    $clicks = [int]$row.Clicks
    $impressions = [int]$row.Impressions
    $ctr = $row.CTR
    $pos = [double]$row.Position

    # Detect language using unicode ranges
    $lang = "English"
    if ($q -match '[\u0600-\u06FF]') {
        $lang = "Arabic"
    } elseif ($q -match '[\u4e00-\u9fff]') {
        $lang = "Chinese"
    } elseif ($q -match '[\u0900-\u097F]') {
        $lang = "Hindi"
    } elseif ($q -match '[\u0980-\u09FF]') {
        $lang = "Bengali"
    }

    # Intent
    $intent = "Informational"
    if (Matches-Any $q $patterns.IntentTool) {
        $intent = "Tool/Transactional"
    } elseif ($q -match 'dailycalchubs|dailycalc') {
        $intent = "Navigational/Brand"
    } elseif (Matches-Any $q $patterns.IntentCommercial) {
        $intent = "Commercial/Investigational"
    }

    # Classification & Candidate Mapping
    $cluster = ""
    $targetUrl = ""
    $confidence = "INFERRED"
    $treatment = ""

    # Confirmed mappings from user
    if ($q -eq "eosb calculation") {
        $cluster = "1. Saudi salary, EOSB and GOSI"
        $targetUrl = "https://dailycalchubs.com/saudi-salary-calculator/eosb/"
        $confidence = "CONFIRMED"
        $treatment = "HIGH-PRIORITY INVESTIGATION (High impressions 40, pos 46.2, page 5, low CTR)"
    } elseif ($q -eq "airline ticket tax calculator") {
        $cluster = "4. Travel, airfare and booking costs"
        $targetUrl = "https://dailycalchubs.com/travel-booking-calculator/flight-cost/"
        $confidence = "CONFIRMED"
        $treatment = "HIGH-PRIORITY INVESTIGATION (Strong relevance, pos 37.1, child page has 868 imp at pos 9.85)"
    }
    # Brand / Navigation
    elseif ($q -match 'dailycalchubs|dailycalc|daily calc') {
        $cluster = "8. Homepage and brand/navigation searches"
        $targetUrl = "https://dailycalchubs.com/"
        $confidence = "INFERRED"
        $treatment = "PROTECT (Brand navigation, high CTR / strong position)"
    }
    # Chinese / foreign / low-relevance single tokens / GPA queries
    elseif ($lang -in @("Chinese", "Hindi", "Bengali") -or 
            $q.ToLower() -in @("yes", "yes please", "the", "calculator", "calculator online", "cal", "oui", "oo", "2", "216", "1500", "5000", "and pricing", "el total", "en total cuánto es", "exactly amount", "nacional") -or
            $q.ToLower() -match 'gpa|معدل|المعدل|الجامع|فصلي|تراكمي') {
        $cluster = "10. Unrelated, ambiguous, foreign-language or low-relevance queries"
        $targetUrl = "N/A (No target)"
        $confidence = "UNMAPPED"
        $treatment = "IRRELEVANT OR POOR-FIT DISCOVERY (Do not target or optimize)"
    }
    # 1. Salary, EOSB, GOSI
    elseif (Matches-Any $q $patterns.Salary) {
        $cluster = "1. Saudi salary, EOSB and GOSI"
        if ($lang -eq "Arabic") {
            if (Matches-Any $q $patterns.SalaryEosb) {
                $targetUrl = "https://dailycalchubs.com/ar/saudi-salary-calculator/eosb/"
            } elseif (Matches-Any $q $patterns.SalaryGosi) {
                $targetUrl = "https://dailycalchubs.com/ar/saudi-salary-calculator/gosi-calculator/"
            } elseif (Matches-Any $q $patterns.SalaryOvertime) {
                $targetUrl = "https://dailycalchubs.com/ar/saudi-salary-calculator/hourly-salary/"
            } else {
                $targetUrl = "https://dailycalchubs.com/ar/saudi-salary-calculator/"
            }
        } else {
            if (Matches-Any $q $patterns.SalaryEosb) {
                $targetUrl = "https://dailycalchubs.com/saudi-salary-calculator/eosb/"
            } elseif (Matches-Any $q $patterns.SalaryGosi) {
                $targetUrl = "https://dailycalchubs.com/saudi-salary-calculator/gosi-calculator/"
            } elseif (Matches-Any $q $patterns.SalaryOvertime) {
                $targetUrl = "https://dailycalchubs.com/saudi-salary-calculator/hourly-salary/"
            } else {
                $targetUrl = "https://dailycalchubs.com/saudi-salary-calculator/"
            }
        }
        $treatment = if ($impressions -ge 5) { "HIGH-PRIORITY INVESTIGATION" } else { "INSUFFICIENT DATA" }
    }
    # 2. Iqama, dependent fees, government
    elseif (Matches-Any $q $patterns.Iqama) {
        $cluster = "2. Iqama, dependent fees and government-related calculations"
        if ($lang -eq "Arabic") {
            if (Matches-Any $q $patterns.IqamaDependent) {
                $targetUrl = "https://dailycalchubs.com/ar/saudi-iqama-calculator/dependent-fee/"
            } elseif (Matches-Any $q $patterns.IqamaMaktab) {
                $targetUrl = "https://dailycalchubs.com/ar/saudi-iqama-calculator/maktab-amal/"
            } else {
                $targetUrl = "https://dailycalchubs.com/ar/saudi-iqama-calculator/iqama-cost/"
            }
        } else {
            if (Matches-Any $q $patterns.IqamaDependent) {
                $targetUrl = "https://dailycalchubs.com/saudi-iqama-calculator/dependent-fee/"
            } elseif (Matches-Any $q $patterns.IqamaMaktab) {
                $targetUrl = "https://dailycalchubs.com/saudi-iqama-calculator/maktab-amal/"
            } else {
                $targetUrl = "https://dailycalchubs.com/saudi-iqama-calculator/iqama-cost/"
            }
        }
        $treatment = if ($clicks -gt 0) { "PROTECT (Clicked query, 1 click, pos 4.0)" } elseif ($impressions -ge 5) { "MEDIUM-PRIORITY OPPORTUNITY" } else { "INSUFFICIENT DATA" }
    }
    # 3. Currency conversion & remittance
    elseif (Matches-Any $q $patterns.Remittance) {
        $cluster = "3. Saudi currency conversion and remittance"
        if ($lang -eq "Arabic") {
            if (Matches-Any $q $patterns.RemittanceComparison) {
                $targetUrl = "https://dailycalchubs.com/ar/saudi-remittance-calculator/remittance-comparison/"
                $treatment = "PROTECT (Clicked query, 1 click, pos 2.0)"
            } else {
                $targetUrl = "https://dailycalchubs.com/ar/saudi-remittance-calculator/"
                $treatment = if ($clicks -gt 0) { "PROTECT" } elseif ($impressions -ge 4) { "MEDIUM-PRIORITY OPPORTUNITY" } else { "INSUFFICIENT DATA" }
            }
        } else {
            if ($q -match 'sar to inr') { $targetUrl = "https://dailycalchubs.com/saudi-remittance-calculator/sar-to-inr/" }
            elseif ($q -match 'sar to pkr') { $targetUrl = "https://dailycalchubs.com/saudi-remittance-calculator/sar-to-pkr/" }
            elseif ($q -match 'sar to bdt') { $targetUrl = "https://dailycalchubs.com/saudi-remittance-calculator/sar-to-bdt/" }
            elseif ($q -match 'tamam|fee') { $targetUrl = "https://dailycalchubs.com/saudi-remittance-calculator/remittance-fee/" }
            else { $targetUrl = "https://dailycalchubs.com/saudi-remittance-calculator/" }
            $treatment = if ($clicks -gt 0) { "PROTECT" } elseif ($impressions -ge 4) { "MEDIUM-PRIORITY OPPORTUNITY" } else { "INSUFFICIENT DATA" }
        }
    }
    # 4. Travel, airfare & booking
    elseif (Matches-Any $q $patterns.Travel) {
        $cluster = "4. Travel, airfare and booking costs"
        if ($lang -eq "Arabic") {
            if (Matches-Any $q $patterns.TravelFlight) { $targetUrl = "https://dailycalchubs.com/ar/travel-booking-calculator/flight-cost/" }
            elseif (Matches-Any $q $patterns.TravelHotel) { $targetUrl = "https://dailycalchubs.com/ar/travel-booking-calculator/hotel-cost/" }
            elseif (Matches-Any $q $patterns.TravelSplit) { $targetUrl = "https://dailycalchubs.com/ar/travel-booking-calculator/expense-split/" }
            else { $targetUrl = "https://dailycalchubs.com/ar/travel-booking-calculator/" }
        } else {
            if (Matches-Any $q $patterns.TravelFlight) { $targetUrl = "https://dailycalchubs.com/travel-booking-calculator/flight-cost/" }
            elseif (Matches-Any $q $patterns.TravelHotel) { $targetUrl = "https://dailycalchubs.com/travel-booking-calculator/hotel-cost/" }
            elseif (Matches-Any $q $patterns.TravelSplit) { $targetUrl = "https://dailycalchubs.com/travel-booking-calculator/expense-split/" }
            else { $targetUrl = "https://dailycalchubs.com/travel-booking-calculator/" }
        }
        $treatment = if ($impressions -ge 5) { "HIGH-PRIORITY INVESTIGATION" } else { "MEDIUM-PRIORITY OPPORTUNITY" }
    }
    # 6. Shariah SIP & investment
    elseif (Matches-Any $q $patterns.SIP) {
        $cluster = "6. Shariah SIP and investment planning"
        if ($lang -eq "Arabic") {
            $targetUrl = "https://dailycalchubs.com/ar/shariah-sip-calculator/sip-calculator/"
        } else {
            $targetUrl = "https://dailycalchubs.com/shariah-sip-calculator/sip-calculator/"
        }
        $treatment = if ($clicks -gt 0 -or $pos -le 10) { "PROTECT (Top 10 ranking)" } else { "MEDIUM-PRIORITY OPPORTUNITY" }
    }
    # 7. Prayer times & utilities
    elseif (Matches-Any $q $patterns.Prayer) {
        $cluster = "7. Prayer times and other utilities"
        if ($lang -eq "Arabic") {
            $targetUrl = "https://dailycalchubs.com/ar/prayer-times/"
        } else {
            $targetUrl = "https://dailycalchubs.com/prayer-times/"
        }
        $treatment = if ($clicks -gt 0) { "PROTECT" } else { "MEDIUM-PRIORITY OPPORTUNITY" }
    }
    # 5. Everyday calculators
    elseif (Matches-Any $q $patterns.Everyday) {
        $cluster = "5. Everyday calculators"
        if ($lang -eq "Arabic") {
            if (Matches-Any $q $patterns.EverydayDate) { $targetUrl = "https://dailycalchubs.com/ar/everyday-smart-calculator/date-difference/" }
            elseif (Matches-Any $q $patterns.EverydayPercentage) { $targetUrl = "https://dailycalchubs.com/ar/everyday-smart-calculator/percentage-calculator/" }
            elseif (Matches-Any $q $patterns.EverydayElectricity) { $targetUrl = "https://dailycalchubs.com/ar/everyday-smart-calculator/electricity-cost-calculator/" }
            elseif (Matches-Any $q $patterns.EverydayFuel) { $targetUrl = "https://dailycalchubs.com/ar/everyday-smart-calculator/fuel-cost-calculator/" }
            else { $targetUrl = "https://dailycalchubs.com/ar/everyday-smart-calculator/" }
        } else {
            if (Matches-Any $q $patterns.EverydayFuel) { $targetUrl = "https://dailycalchubs.com/everyday-smart-calculator/fuel-cost-calculator/" }
            elseif (Matches-Any $q $patterns.EverydayElectricity) { $targetUrl = "https://dailycalchubs.com/everyday-smart-calculator/electricity-cost-calculator/" }
            elseif ($q -match 'bmi|وزن') { $targetUrl = "https://dailycalchubs.com/everyday-smart-calculator/bmi-calculator/" }
            elseif (Matches-Any $q $patterns.EverydayDate) { $targetUrl = "https://dailycalchubs.com/everyday-smart-calculator/date-difference/" }
            elseif (Matches-Any $q $patterns.EverydayPercentage) { $targetUrl = "https://dailycalchubs.com/everyday-smart-calculator/percentage-calculator/" }
            else { $targetUrl = "https://dailycalchubs.com/everyday-smart-calculator/" }
        }
        $treatment = if ($impressions -ge 5) { "MEDIUM-PRIORITY OPPORTUNITY" } else { "INSUFFICIENT DATA" }
    }
    # 9. Guides & informational
    elseif (Matches-Any $q $patterns.Guides) {
        $cluster = "9. Guides and informational searches"
        if ($lang -eq "Arabic") {
            $targetUrl = "https://dailycalchubs.com/ar/guides/"
        } else {
            $targetUrl = "https://dailycalchubs.com/guides/"
        }
        $treatment = "MEDIUM-PRIORITY OPPORTUNITY"
    }
    else {
        $cluster = "10. Unrelated, ambiguous, foreign-language or low-relevance queries"
        $targetUrl = "N/A (Ambiguous/Broad)"
        $confidence = "UNMAPPED"
        $treatment = "IRRELEVANT OR POOR-FIT DISCOVERY"
    }

    $analyzedQueries += [ordered]@{
        Query = $q
        Language = $lang
        Clicks = $clicks
        Impressions = $impressions
        CTR = $ctr
        Position = $pos
        Intent = $intent
        Cluster = $cluster
        TargetUrl = $targetUrl
        Confidence = $confidence
        Treatment = $treatment
    }
}

$analyzedQueries | ConvertTo-Json -Depth 5 | Set-Content "scratch/queries_complete_analysis.json" -Encoding UTF8

Write-Output "Processed all $($analyzedQueries.Count) queries successfully."
