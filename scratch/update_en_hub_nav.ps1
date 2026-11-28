$ErrorActionPreference = "Stop"

$content = [System.IO.File]::ReadAllText('about/index.html', [System.Text.Encoding]::UTF8)

# 1. Title and description
$content = $content.Replace(
  '<title>About DailyCalcHubs — Company Hub, Principles &amp; Legal Governance</title>',
  '<title>About DailyCalcHubs — Precision Everyday Financial &amp; Utility Calculators</title>'
)
$content = $content.Replace(
  '<meta name="description" content="Learn about DailyCalcHubs, our company mission, client-side engineering principles, and institutional governance. Access our official support desk, legal disclaimer, privacy policy, and terms of service.">',
  '<meta name="description" content="Learn about DailyCalcHubs, our mission to simplify everyday finance, remittance, salary, Iqama, and travel calculations for Gulf expatriates and global households.">'
)
$content = $content.Replace(
  '<meta property="og:title" content="About DailyCalcHubs — Company Hub, Principles &amp; Legal Governance">',
  '<meta property="og:title" content="About DailyCalcHubs — Precision Everyday Financial &amp; Utility Calculators">'
)
$content = $content.Replace(
  '<meta property="og:description" content="Learn about DailyCalcHubs, our company mission, client-side engineering principles, and institutional governance. Access our official support desk, legal disclaimer, privacy policy, and terms of service.">',
  '<meta property="og:description" content="Learn about DailyCalcHubs, our mission to provide transparent, high-precision everyday financial, administrative, and travel calculation engines.">'
)
$content = $content.Replace(
  '<meta name="twitter:title" content="About DailyCalcHubs — Company Hub, Principles &amp; Legal Governance">',
  '<meta name="twitter:title" content="About DailyCalcHubs — Precision Everyday Financial &amp; Utility Calculators">'
)
$content = $content.Replace(
  '<meta name="twitter:description" content="Learn about DailyCalcHubs, our company mission, client-side engineering principles, and institutional governance. Access our official support desk, legal disclaimer, privacy policy, and terms of service.">',
  '<meta name="twitter:description" content="Learn about DailyCalcHubs, our mission to provide transparent, high-precision everyday financial, administrative, and travel calculation engines.">'
)

# 2. Mega Menu tab
$oldMegaTab = @"
          <button type="button" class="mega-cat-tab" role="tab" id="tab-about" aria-selected="false" aria-controls="panel-about" data-cat="about" tabindex="-1">
            <span class="mega-cat-icon-badge" style="background:#eef2ff; color:#4f46e5; border:1px solid #c7d2fe;">
              <i class="fas fa-building"></i>
            </span>
            <span class="mega-cat-tab-title">Company</span>
            <span class="mega-cat-tab-count">5</span>
            <i class="fas fa-chevron-right mega-tab-arrow"></i>
          </button>
"@

$newMegaTab = @"
          <button type="button" class="mega-cat-tab" role="tab" id="tab-about" aria-selected="false" aria-controls="panel-about" data-cat="about" tabindex="-1">
            <span class="mega-cat-icon-badge" style="background:#eef2ff; color:#4f46e5; border:1px solid #c7d2fe;">
              <i class="fas fa-building"></i>
            </span>
            <span class="mega-cat-tab-title">About Us</span>
            <span class="mega-cat-tab-count">4</span>
            <i class="fas fa-chevron-right mega-tab-arrow"></i>
          </button>
"@

$oldMegaTabNorm = $oldMegaTab.Replace("`r`n", "`n")
$newMegaTabNorm = $newMegaTab.Replace("`r`n", "`n")
$contentNorm = $content.Replace("`r`n", "`n")

if (-not $contentNorm.Contains($oldMegaTabNorm)) {
    throw "oldMegaTab not found in about/index.html"
}
$contentNorm = $contentNorm.Replace($oldMegaTabNorm, $newMegaTabNorm)

# 3. Mega Menu Panel
$oldMegaPanel = @"
          <div class="mega-category-panel" id="panel-about" role="tabpanel" aria-labelledby="tab-about">
            <div class="mega-panel-header">
              <div class="mega-panel-title-group">
                <span class="mega-cat-icon-badge" style="background:#eef2ff; color:#4f46e5; border:1px solid #c7d2fe; width:32px; height:32px; font-size:14px;">
                  <i class="fas fa-building"></i>
                </span>
                <div>
                  <div class="mega-panel-title">Company</div>
                  <p class="mega-panel-desc">Company information and legal policies</p>
                </div>
              </div>
              <a href="/about/" class="mega-panel-hub-btn">
                <span>About DailyCalcHubs</span>
                <i class="fas fa-arrow-right"></i>
              </a>
            </div>
            <div class="mega-panel-tools-grid"></div>
          </div>
"@

$newMegaPanel = @"
          <div class="mega-category-panel" id="panel-about" role="tabpanel" aria-labelledby="tab-about">
            <div class="mega-panel-header">
              <div class="mega-panel-title-group">
                <span class="mega-cat-icon-badge" style="background:#eef2ff; color:#4f46e5; border:1px solid #c7d2fe; width:32px; height:32px; font-size:14px;">
                  <i class="fas fa-building"></i>
                </span>
                <div>
                  <div class="mega-panel-title">About Us</div>
                  <p class="mega-panel-desc">Company information and legal policies</p>
                </div>
              </div>
              <a href="/about/" class="mega-panel-hub-btn">
                <span>About Us</span>
                <i class="fas fa-arrow-right"></i>
              </a>
            </div>
            <div class="mega-panel-tools-grid"></div>
          </div>
"@

$oldMegaPanelNorm = $oldMegaPanel.Replace("`r`n", "`n")
$newMegaPanelNorm = $newMegaPanel.Replace("`r`n", "`n")

if (-not $contentNorm.Contains($oldMegaPanelNorm)) {
    throw "oldMegaPanel not found in about/index.html"
}
$contentNorm = $contentNorm.Replace($oldMegaPanelNorm, $newMegaPanelNorm)

# 4. Desktop #aboutUsDropdown
$oldAboutDropdown = @"
          <div class="nav-dropdown-item category-dropdown-item" id="aboutUsDropdown">
            <button type="button" class="nav-link-item nav-dropdown-btn active" aria-expanded="false" aria-haspopup="true">
              <span>Company</span>
              <i class="fas fa-chevron-down nav-dropdown-arrow"></i>
            </button>
            <div class="category-dropdown-menu" role="menu">
              <a href="/about/" class="category-dropdown-link active" aria-current="page" role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">About DailyCalcHubs</span>
              </a>
              <a href="/contact/" class="category-dropdown-link" role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Contact &amp; Support</span>
              </a>
              <a href="/disclaimer/" class="category-dropdown-link" role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Disclaimer</span>
              </a>
              <a href="/privacy-policy/" class="category-dropdown-link" role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Privacy Policy</span>
              </a>
              <a href="/terms/" class="category-dropdown-link" role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Terms of Service</span>
              </a>
            </div>
          </div>
"@

$newAboutDropdown = @"
          <div class="nav-dropdown-item category-dropdown-item" id="aboutUsDropdown">
            <a href="/about/" class="nav-link-item about-hub-link active" aria-current="page">About Us</a>
            <button type="button" class="nav-dropdown-btn about-arrow-btn" aria-expanded="false" aria-haspopup="true" aria-label="Toggle About Us menu">
              <i class="fas fa-chevron-down nav-dropdown-arrow"></i>
            </button>
            <div class="category-dropdown-menu" role="menu">
              <a href="/contact/" class="category-dropdown-link" role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Contact &amp; Support</span>
              </a>
              <a href="/disclaimer/" class="category-dropdown-link" role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Disclaimer</span>
              </a>
              <a href="/privacy-policy/" class="category-dropdown-link" role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Privacy Policy</span>
              </a>
              <a href="/terms/" class="category-dropdown-link" role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Terms of Service</span>
              </a>
            </div>
          </div>
"@

$oldAboutDropdownNorm = $oldAboutDropdown.Replace("`r`n", "`n")
$newAboutDropdownNorm = $newAboutDropdown.Replace("`r`n", "`n")

if (-not $contentNorm.Contains($oldAboutDropdownNorm)) {
    throw "oldAboutDropdown not found in about/index.html"
}
$contentNorm = $contentNorm.Replace($oldAboutDropdownNorm, $newAboutDropdownNorm)

# 5. Breadcrumbs
$oldBreadcrumb = "<span>Company Hub (About Us)</span>"
$newBreadcrumb = "<span>About Us</span>"

if (-not $contentNorm.Contains($oldBreadcrumb)) {
    throw "oldBreadcrumb not found in about/index.html"
}
$contentNorm = $contentNorm.Replace($oldBreadcrumb, $newBreadcrumb)

# 6. Hero badge
$oldBadge = '<div class="badge-pill"><i class="fas fa-building"></i> Company Hub &amp; Institutional Governance</div>'
$newBadge = '<div class="badge-pill"><i class="fas fa-circle-info"></i> Transparent Everyday Computation</div>'

if (-not $contentNorm.Contains($oldBadge)) {
    throw "oldBadge not found in about/index.html"
}
$contentNorm = $contentNorm.Replace($oldBadge, $newBadge)

$final = $contentNorm.Replace("`n", "`r`n")
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText('about/index.html', $final, $utf8NoBom)
Write-Output "Successfully updated about/index.html"
