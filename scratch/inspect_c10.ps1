$qData = Get-Content "scratch/queries_complete_analysis.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$c10 = $qData | Where-Object { $_.Cluster -match "10\." }
Write-Output "Total in Cluster 10: $($c10.Count)"
$c10 | Select-Object Query, Language, Impressions, Position | Format-Table -AutoSize
