$nav = Get-Content -Path "navigation-data.json" -Raw | ConvertFrom-Json
foreach ($c in $nav.categories) {
    Write-Host "Category: $($c.key)"
    Write-Host "  enHub: $($c.enHub)"
    Write-Host "  arHub: $($c.arHub)"
    Write-Host "  enTools count: $($c.enTools.Count)"
    Write-Host "  arTools count: $($c.arTools.Count)"
    Write-Host "  First tool EN: $($c.enTools[0].title) ($($c.enTools[0].url))"
    Write-Host "  First tool AR: $($c.arTools[0].title) ($($c.arTools[0].url))"
}
