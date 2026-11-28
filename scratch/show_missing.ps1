$pairs = Get-Content "scratch/bilingual_page_pairs.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$missing = $pairs | Where-Object { $_.ArRel -eq "MISSING" }
$missing | Format-Table
