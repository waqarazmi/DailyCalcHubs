$navJsonRaw = Get-Content -Path "navigation-data.json" -Raw
$navJson = $navJsonRaw | ConvertFrom-Json

$mobileNavRaw = Get-Content -Path "mobile-nav.js" -Raw
if ($mobileNavRaw -match 'var DCH_DEFAULT_NAV_DATA = (\{[\s\S]*?\n  \};)') {
    $defaultNavJsonRaw = $matches[1].TrimEnd(';')
    $defaultNav = $defaultNavJsonRaw | ConvertFrom-Json
    Write-Host "Both JSONs parsed successfully!"
    Write-Host "navJson categories: $($navJson.categories.Count)"
    Write-Host "defaultNav categories: $($defaultNav.categories.Count)"

    foreach ($cat in $navJson.categories) {
        $defCat = $defaultNav.categories | Where-Object { $_.key -eq $cat.key }
        if (-not $defCat) {
            Write-Host "MISSING in defaultNav: $($cat.key)"
        } else {
            $enDiff = ($cat.enTools.Count) - ($defCat.enTools.Count)
            $arDiff = ($cat.arTools.Count) - ($defCat.arTools.Count)
            if ($enDiff -ne 0 -or $arDiff -ne 0) {
                Write-Host "COUNT MISMATCH in $($cat.key): enTools diff: $enDiff, arTools diff: $arDiff"
            }
        }
    }
} else {
    Write-Host "Could not extract DCH_DEFAULT_NAV_DATA from mobile-nav.js"
}
