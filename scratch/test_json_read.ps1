$patterns = Get-Content "scratch/keyword_patterns.json" -Raw -Encoding UTF8 | ConvertFrom-Json
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
Write-Output "Salary Arabic terms:"
$patterns.Salary | Where-Object { $_ -match '[\u0600-\u06FF]' } | ForEach-Object { Write-Output "  $_" }
