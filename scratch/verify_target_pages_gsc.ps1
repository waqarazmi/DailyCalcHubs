[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$targetUrls = @(
    "https://dailycalchubs.com/travel-booking-calculator/",
    "https://dailycalchubs.com/travel-booking-calculator/expense-split/",
    "https://dailycalchubs.com/saudi-salary-calculator/",
    "https://dailycalchubs.com/saudi-salary-calculator/eosb/",
    "https://dailycalchubs.com/saudi-remittance-calculator/sar-to-inr/",
    "https://dailycalchubs.com/everyday-smart-calculator/fuel-cost-calculator/",
    "https://dailycalchubs.com/saudi-salary-calculator/salary-increment/",
    "https://dailycalchubs.com/saudi-remittance-calculator/remittance-fee/",
    "https://dailycalchubs.com/ar/terms/"
)

$gscPages = Import-Csv "scratch/gsc_export_20261109/Pages.csv" -Encoding UTF8

Write-Output "=== 9 TARGET PAGES GSC VERIFICATION FROM PAGES.CSV ==="
foreach ($t in $targetUrls) {
    $exact = $gscPages | Where-Object { $_.'Top pages'.Trim() -eq $t }
    $variants = $gscPages | Where-Object { $_.'Top pages'.Trim() -like "$t*" -and $_.'Top pages'.Trim() -ne $t }
    
    Write-Output "Target: $t"
    if ($exact) {
        Write-Output "  Exact Match: Clicks=$($exact.Clicks) | Imp=$($exact.Impressions) | CTR=$($exact.CTR) | Pos=$($exact.Position)"
    } else {
        Write-Output "  Exact Match: NOT FOUND"
    }
    if ($variants) {
        Write-Output "  URL Variants found: $($variants.Count)"
        foreach ($v in $variants) {
            Write-Output "    - $($v.'Top pages'): Clicks=$($v.Clicks), Imp=$($v.Impressions), CTR=$($v.CTR), Pos=$($v.Position)"
        }
    } else {
        Write-Output "  URL Variants: None"
    }
    Write-Output ""
}
