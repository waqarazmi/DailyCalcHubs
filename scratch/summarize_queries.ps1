$qData = Get-Content "scratch/queries_complete_analysis.json" -Raw -Encoding UTF8 | ConvertFrom-Json

Write-Output "Total queries in JSON: $($qData.Count)"

Write-Output "`n=== CLUSTER SUMMARY ==="
$qData | Group-Object -Property Cluster | Select-Object Name, Count | Format-Table -AutoSize

Write-Output "`n=== LANGUAGE SUMMARY ==="
$qData | Group-Object -Property Language | Select-Object Name, Count | Format-Table -AutoSize

Write-Output "`n=== TOP QUERIES BY IMPRESSIONS IN CLUSTER 1 (Salary/EOSB/GOSI) ==="
$qData | Where-Object { $_.Cluster -match "1\." } | Sort-Object { [int]$_.Impressions } -Descending | Select-Object Query, Language, Impressions, Position, TargetUrl, Confidence | Format-Table -AutoSize

Write-Output "`n=== TOP QUERIES BY IMPRESSIONS IN CLUSTER 4 (Travel) ==="
$qData | Where-Object { $_.Cluster -match "4\." } | Sort-Object { [int]$_.Impressions } -Descending | Select-Object Query, Language, Impressions, Position, TargetUrl, Confidence | Format-Table -AutoSize
