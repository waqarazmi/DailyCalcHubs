$json = Get-Content -Raw -Encoding UTF8 "navigation-data.json" | ConvertFrom-Json
$cat = $json.categories | Where-Object { $_.id -eq 'about' }
$cat | ConvertTo-Json -Depth 5
