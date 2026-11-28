$nav = Get-Content -Path "navigation-data.json" -Raw | ConvertFrom-Json

foreach ($cat in $nav.categories) {
    Write-Host "Category: $($cat.key)"
    Write-Host "  enHub: $($cat.enHub)"
    Write-Host "  arHub: $($cat.arHub)"
    Write-Host "  enTools count: $($cat.enTools.Count)"
    Write-Host "  First 3 enTools:"
    for ($i = 0; $i -lt [Math]::Min(3, $cat.enTools.Count); $i++) {
        Write-Host "    $($cat.enTools[$i].url) - $($cat.enTools[$i].title)"
    }
    # Check if hub itself is in enTools
    $hasHub = $cat.enTools | Where-Object { $_.url -eq $cat.enHub -or $_.url -eq ($cat.enHub.TrimEnd('/') + '/') }
    Write-Host "  Does enTools contain enHub? $([bool]$hasHub)"
}
