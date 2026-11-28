$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
$json = Get-Content -Path (Join-Path $artifactDir "audit_category_highlight_results.json") -Raw | ConvertFrom-Json

Write-Host "Total entries audited: $($json.Count)"

Write-Host "`n=== 1. SAUDI IQAMA PAGES (16) ==="
$iqamaPages = $json | Where-Object { $_.page.cat -eq 'iqama' }
foreach ($item in $iqamaPages) {
    $p = $item.page
    $d = $item.desktop
    $dk = $item.darkDesktop
    $m = $item.mobile
    
    $activeMenuLinkHref = if ($d.activeMenuLinks.Count -gt 0) { ($d.activeMenuLinks | ForEach-Object { $_.href }) -join ", " } else { "NONE" }
    
    Write-Host "`nPage: $($p.url) (Lang: $($p.lang), isHub: $($p.isHub))"
    Write-Host "  Desktop Dropdown in DOM: $($d.hasDropdown) (Parent: $($d.dropdownInDom))"
    Write-Host "  Desktop Btn Active: $($d.btnActive) (Classes: $($d.btnClasses))"
    Write-Host "  Desktop Btn Text: '$($d.btnText)'"
    Write-Host "  Desktop Btn Color: $($d.btnStyles.color), FontWeight: $($d.btnStyles.fontWeight)"
    Write-Host "  Desktop ::after Content: $($d.afterStyles.content), Bg: $($d.afterStyles.background)"
    Write-Host "  Desktop Menu Links Total: $($d.menuLinksCount)"
    Write-Host "  Desktop Active Menu Link(s): $activeMenuLinkHref"
    Write-Host "  Dark Mode Color: $($dk.color), Dark ::after Bg: $($dk.afterBg)"
    Write-Host "  Mobile Dropdown Hidden: $($m.desktopDropdownHidden)"
    Write-Host "  Mobile Active Accordion: $($m.activeAccordion.cat) - '$($m.activeAccordion.title)' (Expanded: $($m.activeAccordion.isExpanded))"
    $mobActiveLinks = if ($m.activeMobileLinks.Count -gt 0) { ($m.activeMobileLinks | ForEach-Object { $_.href }) -join ", " } else { "NONE" }
    Write-Host "  Mobile Active Links: $mobActiveLinks"
}

Write-Host "`n=== 2. OTHER CATEGORIES ==="
$otherPages = $json | Where-Object { $_.page.cat -ne 'iqama' -and $_.page.cat -ne 'home' -and $_.page.cat -ne 'prayer' -and $_.page.cat -ne 'about' }
foreach ($item in $otherPages) {
    $p = $item.page
    $d = $item.desktop
    $activeMenuLinkHref = if ($d.activeMenuLinks.Count -gt 0) { ($d.activeMenuLinks | ForEach-Object { $_.href }) -join ", " } else { "NONE" }
    Write-Host "Page: $($p.url) | BtnActive: $($d.btnActive) | BtnText: '$($d.btnText)' | ActiveMenuLink: $activeMenuLinkHref"
}

Write-Host "`n=== 3. EXCLUDED PAGES (Home, Prayer, About) ==="
$excluded = $json | Where-Object { $_.page.cat -in @('home', 'prayer', 'about') }
foreach ($item in $excluded) {
    $p = $item.page
    $d = $item.desktop
    Write-Host "Page: $($p.url) | HasDropdown: $($d.hasDropdown) | AboutHubActive: $($d.aboutHubActive) | AboutBtnActive: $($d.aboutBtnActive)"
}
