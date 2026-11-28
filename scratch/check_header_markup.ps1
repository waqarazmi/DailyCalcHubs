$curr = (Get-Location).Path
$htmlFiles = Get-ChildItem -Path $curr -Filter '*.html' -Recurse | Where-Object { $_.FullName -notmatch '\\DailyCalcHubs_Live\\scratch\\' }
Write-Host "Total tracked HTML files: $($htmlFiles.Count)"

$results = @()

foreach ($file in $htmlFiles) {
    $content = Get-Content -Path $file.FullName -Raw
    $relPath = $file.FullName.Replace("$curr\", "").Replace("\", "/")
    
    $hasMainNavigation = $content -match 'class="[^"]*main-navigation[^"]*"'
    $hasAboutUsDropdown = $content -match 'id="aboutUsDropdown"'
    $hasExploreToolsDropdown = $content -match 'id="exploreToolsDropdown"'
    $hasMobileMenuBtn = $content -match 'id="mobileMenuBtn"'
    $hasMobileNavDrawer = $content -match 'class="[^"]*mobile-nav-drawer[^"]*"'
    $hasMobileNavJs = $content -match 'mobile-nav\.js'
    
    $results += [PSCustomObject]@{
        Path = $relPath
        hasMainNavigation = $hasMainNavigation
        hasAboutUsDropdown = $hasAboutUsDropdown
        hasExploreToolsDropdown = $hasExploreToolsDropdown
        hasMobileMenuBtn = $hasMobileMenuBtn
        hasMobileNavDrawer = $hasMobileNavDrawer
        hasMobileNavJs = $hasMobileNavJs
    }
}

$missingAbout = $results | Where-Object { -not $_.hasAboutUsDropdown }
$missingNav = $results | Where-Object { -not $_.hasMainNavigation }
$missingJs = $results | Where-Object { -not $_.hasMobileNavJs }

Write-Host "Files missing #aboutUsDropdown: $($missingAbout.Count)"
foreach ($m in $missingAbout) {
    Write-Host "  Missing About: $($m.Path)"
}

Write-Host "Files missing main-navigation: $($missingNav.Count)"
foreach ($m in $missingNav) {
    Write-Host "  Missing Nav: $($m.Path)"
}

Write-Host "Files missing mobile-nav.js: $($missingJs.Count)"
foreach ($m in $missingJs) {
    Write-Host "  Missing JS: $($m.Path)"
}
