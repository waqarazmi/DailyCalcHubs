$js = Get-Content -Path 'mobile-nav.js' -Raw
if ($js -match 'var DCH_DEFAULT_NAV_DATA\s*=\s*(\{.*?\});') {
    $jsonStr = $matches[1]
    $data = $jsonStr | ConvertFrom-Json
    Write-Output "DCH_DEFAULT_NAV_DATA Categories Count: $($data.categories.Count)"
    foreach ($cat in $data.categories) {
        Write-Output "Category: $($cat.key) | enHub: $($cat.enHub) | arHub: $($cat.arHub)"
        Write-Output "  enTools: $($cat.enTools.Count) | arTools: $($cat.arTools.Count)"
        if ($cat.key -eq 'iqama') {
            Write-Output "  Iqama enTools:"
            foreach ($t in $cat.enTools) { Write-Output "    EN: $($t.url)" }
            Write-Output "  Iqama arTools:"
            foreach ($t in $cat.arTools) { Write-Output "    AR: $($t.url)" }
        }
    }
} else {
    Write-Output "Could not match DCH_DEFAULT_NAV_DATA"
}
