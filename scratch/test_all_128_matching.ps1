$curr = (Get-Location).Path
$htmlFiles = Get-ChildItem -Path $curr -Filter '*.html' -Recurse | Where-Object { 
    $_.FullName -notmatch '\\DailyCalcHubs_Live\\scratch\\' -and $_.Name -ne '404.html' 
}

# Load navigation-data.json
$nav = Get-Content -Path "navigation-data.json" -Raw | ConvertFrom-Json

$excludedPaths = @(
    '/',
    '/ar',
    '/prayer-times',
    '/ar/prayer-times',
    '/about',
    '/ar/about',
    '/contact',
    '/ar/contact',
    '/disclaimer',
    '/ar/disclaimer',
    '/privacy-policy',
    '/ar/privacy-policy',
    '/terms',
    '/ar/terms'
)

function Norm-Url($u) {
    if (-not $u) { return '' }
    $clean = $u -replace '/index\.html$', '' -replace '/+$', ''
    if ($clean -eq '') { return '/' }
    return $clean.ToLower()
}

$results = @()

foreach ($f in $htmlFiles) {
    $rel = $f.FullName.Substring($curr.Length).Replace("\", "/")
    $rawPath = $rel.Replace("/index.html", "/")
    if ($rawPath -eq "") { $rawPath = "/" }
    $cleanPath = Norm-Url $rawPath
    $isAr = ($cleanPath.StartsWith('/ar/') -or $cleanPath -eq '/ar')

    $isExcluded = $excludedPaths -contains $cleanPath

    $targetCat = $null
    $matchRule = $null

    if (-not $isExcluded) {
        foreach ($cat in $nav.categories) {
            if ($cat.key -eq 'prayer' -or $cat.key -eq 'about') { continue }
            $normEnHub = Norm-Url $cat.enHub
            $normArHub = Norm-Url $cat.arHub

            # 1. Hub page match
            if ($cleanPath -eq $normEnHub -or $cleanPath -eq $normArHub) {
                $targetCat = $cat
                $matchRule = "1. Hub page match ($($cat.key))"
                break
            }

            # 2. Exact tool URL match
            $tList = if ($isAr) { $cat.arTools } else { $cat.enTools }
            if ($tList) {
                foreach ($t in $tList) {
                    if ($cleanPath -eq (Norm-Url $t.url)) {
                        $targetCat = $cat
                        $matchRule = "2. Exact tool match ($($cat.key): $($t.url))"
                        break
                    }
                }
            }
            if ($targetCat) { break }

            # 3. Fallback check for the other language tools list
            $altList = if ($isAr) { $cat.enTools } else { $cat.arTools }
            if ($altList) {
                foreach ($at in $altList) {
                    if ($cleanPath -eq (Norm-Url $at.url)) {
                        $targetCat = $cat
                        $matchRule = "3. Alt tool match ($($cat.key): $($at.url))"
                        break
                    }
                }
            }
            if ($targetCat) { break }

            # 4. Prefix match
            if (($normEnHub -and $normEnHub -ne '/' -and ($cleanPath -eq $normEnHub -or $cleanPath.StartsWith($normEnHub + '/'))) -or
                ($normArHub -and $normArHub -ne '/' -and ($cleanPath -eq $normArHub -or $cleanPath.StartsWith($normArHub + '/')))) {
                $targetCat = $cat
                $matchRule = "4. Prefix match ($($cat.key))"
                break
            }
        }

        # Historical mapping /guides/
        if (-not $targetCat -and ($cleanPath -eq '/guides' -or $cleanPath -eq '/ar/guides' -or $cleanPath.StartsWith('/guides/') -or $cleanPath.StartsWith('/ar/guides/'))) {
            $targetCat = $nav.categories | Where-Object { $_.key -eq 'remittance' } | Select-Object -First 1
            $matchRule = "Historical guides match"
        }
    }

    $results += [PSCustomObject]@{
        RawPath = $rawPath
        CleanPath = $cleanPath
        IsAr = $isAr
        IsExcluded = $isExcluded
        MatchedCategory = if ($targetCat) { $targetCat.key } else { "NONE" }
        MatchRule = $matchRule
    }
}

Write-Host "Total pages evaluated: $($results.Count)"
$matched = $results | Where-Object { $_.MatchedCategory -ne 'NONE' }
$excluded = $results | Where-Object { $_.IsExcluded }
$unmatched = $results | Where-Object { $_.MatchedCategory -eq 'NONE' -and -not $_.IsExcluded }

Write-Host "Matched pages (Category Dropdown SHOULD show): $($matched.Count)"
Write-Host "Excluded pages (Category Dropdown SHOULD NOT show): $($excluded.Count)"
Write-Host "UNMATCHED pages (Category Dropdown MISSING unexpectedly): $($unmatched.Count)"

foreach ($u in $unmatched) {
    Write-Host "   UNMATCHED: $($u.CleanPath)"
}
