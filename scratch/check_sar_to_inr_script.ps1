[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$html = [System.IO.File]::ReadAllText("saudi-remittance-calculator/sar-to-inr/index.html", [System.Text.Encoding]::UTF8)

# Find script lines defining rates or timestamps
$scriptLines = $html -split "`n" | Where-Object { $_ -match 'rate|Rate|fetch|update|date|timestamp' } | Select-Object -First 15
$scriptLines | ForEach-Object { Write-Output $_.Trim() }
