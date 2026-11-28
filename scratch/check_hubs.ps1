$nav = Get-Content -Path "navigation-data.json" -Raw | ConvertFrom-Json
foreach ($c in $nav.categories) {
    Write-Host "$($c.key) | enHub: $($c.enHub) | arHub: $($c.arHub)"
}
