$json = Get-Content -Raw -Encoding UTF8 "navigation-data.json" | ConvertFrom-Json
$json.categories | ForEach-Object { Write-Output "Category: $($_.id) / $($_.name) / $($_.arName)" }
