$curr = (Get-Location).Path
$htmlFiles = Get-ChildItem -Path $curr -Filter '*.html' -Recurse | Where-Object { 
    $_.FullName -notmatch '\\DailyCalcHubs_Live\\scratch\\' -and $_.Name -ne '404.html' 
}

$inventory = @()

foreach ($f in $htmlFiles) {
    $rel = $f.FullName.Substring($curr.Length).Replace("\", "/")
    # normalize path like web server: e.g. /saudi-iqama-calculator/index.html -> /saudi-iqama-calculator/
    $webPath = $rel.Replace("/index.html", "/")
    if ($webPath -eq "") { $webPath = "/" }
    $isAr = $webPath.StartsWith("/ar/") -or $webPath -eq "/ar/"

    $inventory += [PSCustomObject]@{
        FilePath = $rel
        WebPath = $webPath
        IsAr = $isAr
    }
}

$inventory = $inventory | Sort-Object WebPath
Write-Host "Total valid web pages: $($inventory.Count)"

# Group by category prefix
$groups = @{}
foreach ($item in $inventory) {
    $p = $item.WebPath
    $cat = "other"
    if ($p -match '^/(ar/)?saudi-iqama-calculator') { $cat = "iqama" }
    elseif ($p -match '^/(ar/)?saudi-remittance-calculator|^/(ar/)?guides') { $cat = "remittance" }
    elseif ($p -match '^/(ar/)?saudi-salary-calculator') { $cat = "salary" }
    elseif ($p -match '^/(ar/)?everyday-smart-calculator') { $cat = "everyday" }
    elseif ($p -match '^/(ar/)?shariah-sip-calculator') { $cat = "sip" }
    elseif ($p -match '^/(ar/)?travel-booking-calculator') { $cat = "travel" }
    elseif ($p -match '^/(ar/)?prayer-times') { $cat = "prayer" }
    elseif ($p -match '^/(ar/)?(about|contact|disclaimer|privacy-policy|terms)') { $cat = "about/legal" }
    elseif ($p -eq '/' -or $p -eq '/ar/') { $cat = "home" }
    
    if (-not $groups.ContainsKey($cat)) { $groups[$cat] = @() }
    $groups[$cat] += $item
}

foreach ($k in $groups.Keys) {
    Write-Host "Category $k : $($groups[$k].Count) pages"
    foreach ($pg in $groups[$k]) {
        Write-Host "   $($pg.WebPath) (ar=$($pg.IsAr))"
    }
}
