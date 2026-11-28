$json = Get-Content -Path 'navigation-data.json' -Raw | ConvertFrom-Json
foreach ($cat in $json.categories) {
    if ($cat.key -eq 'iqama') {
        Write-Output "KEY: $($cat.key)"
        Write-Output "enHub: $($cat.enHub)"
        Write-Output "arHub: $($cat.arHub)"
        Write-Output "enTools count: $($cat.enTools.Count)"
        foreach ($t in $cat.enTools) {
            Write-Output "  EN: $($t.url) -> $($t.title)"
        }
        Write-Output "arTools count: $($cat.arTools.Count)"
        foreach ($t in $cat.arTools) {
            Write-Output "  AR: $($t.url) -> $($t.title)"
        }
    }
}
