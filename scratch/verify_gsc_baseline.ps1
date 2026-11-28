$dir = "c:\Users\HP\.gemini\antigravity\scratch\DailyCalcHubs_Live\scratch\gsc_export_20261109"

function Audit-Csv($filename, $clickCol = "Clicks", $impCol = "Impressions") {
    $filePath = Join-Path $dir $filename
    if (-not (Test-Path $filePath)) {
        return @{ File = $filename; Status = "Missing" }
    }
    $csv = Import-Csv -Path $filePath -Encoding UTF8
    $rowCount = $csv.Count
    $clicks = 0
    $impressions = 0
    
    if ($csv[0].PSObject.Properties[$clickCol]) {
        foreach ($r in $csv) {
            $c = [double]$r.$clickCol
            $clicks += $c
        }
    }
    if ($csv[0].PSObject.Properties[$impCol]) {
        foreach ($r in $csv) {
            $i = [double]$r.$impCol
            $impressions += $i
        }
    }
    return [ordered]@{
        File = $filename
        Rows = $rowCount
        Clicks = $clicks
        Impressions = $impressions
    }
}

$files = @("Queries.csv", "Pages.csv", "Chart.csv", "Countries.csv", "Devices.csv", "Search appearance.csv", "Filters.csv")
$results = @()
foreach ($f in $files) {
    $results += Audit-Csv $f
}

Write-Output "=== CSV RECALCULATED BASELINE ==="
$results | Format-Table -AutoSize

Write-Output "`n=== FILTERS.CSV ==="
Get-Content (Join-Path $dir "Filters.csv")

Write-Output "`n=== SEARCH APPEARANCE.CSV ==="
Get-Content (Join-Path $dir "Search appearance.csv")

Write-Output "`n=== USER CONFIRMED QUERIES IN QUERIES.CSV ==="
$queriesCsv = Import-Csv (Join-Path $dir "Queries.csv") -Encoding UTF8
$eosb = $queriesCsv | Where-Object { $_.'Top queries' -match "eosb calculation" }
Write-Output "EOSB query row:"
$eosb | Format-List

$flight = $queriesCsv | Where-Object { $_.'Top queries' -match "airline ticket tax calculator" }
Write-Output "Flight Tax query row:"
$flight | Format-List
