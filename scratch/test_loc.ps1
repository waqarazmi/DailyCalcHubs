$curr = Get-Location
Write-Host "Current location: $curr"
$files = Get-ChildItem -Path $curr -Filter "*.html" -Recurse
Write-Host "Count: $($files.Count)"
