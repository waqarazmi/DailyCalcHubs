[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$pages = Get-Content "scratch/page_complete_seo_audit.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$queries = Get-Content "scratch/queries_complete_analysis.json" -Raw -Encoding UTF8 | ConvertFrom-Json

function Analyze-Group($name, $filterPattern) {
    Write-Output "`n======================================================="
    Write-Output "GROUP: $name"
    Write-Output "======================================================="
    $groupPages = $pages | Where-Object { $_.RelPath -match $filterPattern -and -not $_.RelPath.StartsWith("ar/") }
    Write-Output "--- ENGLISH PAGES IN GROUP ---"
    $groupPages | Select-Object RelPath, Title, H1, Clicks, Impressions, Position | Format-Table -AutoSize

    Write-Output "--- RELATED QUERIES IN GSC ---"
    $groupQueries = $queries | Where-Object { $_.TargetUrl -in ($groupPages | ForEach-Object { $_.Canonical }) }
    if ($groupQueries.Count -gt 0) {
        $groupQueries | Select-Object Query, Impressions, Position, TargetUrl, Confidence | Format-Table -AutoSize
    } else {
        Write-Output "  (No direct mapped queries in visible GSC data)"
    }
}

Analyze-Group "1. Salary vs EOSB vs Settlement" "saudi-salary-calculator/(index\.html|eosb|final-settlement)"
Analyze-Group "2. Iqama Cost vs Renewal vs Dependent" "saudi-iqama-calculator/(index\.html|iqama-cost|renewal-fee|dependent-fee)"
Analyze-Group "3. Travel Booking vs Flight vs Hotel vs Split" "travel-booking-calculator/(index\.html|flight-cost|hotel-cost|expense-split|travel-budget)"
Analyze-Group "4. SIP Calculator vs Lump Sum vs Goal" "shariah-sip-calculator/(index\.html|sip-calculator|lump-sum-calculator|sip-goal-calculator)"
