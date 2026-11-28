$ErrorActionPreference = "Stop"

$text = [System.IO.File]::ReadAllText('about/index.html', [System.Text.Encoding]::UTF8)

$emDash = [System.Text.RegularExpressions.Regex]::Unescape("\u2014")

# 1. Meta / titles
$oldTitle = ('  <title>About DailyCalcHubs {0} Company Hub, Principles &amp; Legal Governance</title>' -f $emDash)
$newTitle = ('  <title>About DailyCalcHubs {0} Precision Everyday Financial &amp; Utility Calculators</title>' -f $emDash)

$oldMetaDesc = '  <meta name="description" content="Learn about DailyCalcHubs, our company mission, client-side engineering principles, and institutional governance. Access our official support desk, legal disclaimer, privacy policy, and terms of service.">'
$newMetaDesc = '  <meta name="description" content="Learn about DailyCalcHubs, our mission to simplify everyday finance, remittance, salary, Iqama, and travel calculations for Gulf expatriates and global households.">'

$oldOgTitle = ('  <meta property="og:title" content="About DailyCalcHubs {0} Company Hub, Principles &amp; Legal Governance">' -f $emDash)
$newOgTitle = ('  <meta property="og:title" content="About DailyCalcHubs {0} Precision Everyday Financial &amp; Utility Calculators">' -f $emDash)

$oldOgDesc = '  <meta property="og:description" content="Learn about DailyCalcHubs, our company mission, client-side engineering principles, and institutional governance. Access our official support desk, legal disclaimer, privacy policy, and terms of service.">'
$newOgDesc = '  <meta property="og:description" content="Learn about DailyCalcHubs, our mission to provide transparent, high-precision everyday financial, administrative, and travel calculation engines.">'

$oldTwTitle = ('  <meta name="twitter:title" content="About DailyCalcHubs {0} Company Hub, Principles &amp; Legal Governance">' -f $emDash)
$newTwTitle = ('  <meta name="twitter:title" content="About DailyCalcHubs {0} Precision Everyday Financial &amp; Utility Calculators">' -f $emDash)

$oldTwDesc = '  <meta name="twitter:description" content="Learn about DailyCalcHubs, our company mission, client-side engineering principles, and institutional governance. Access our official support desk, legal disclaimer, privacy policy, and terms of service.">'
$newTwDesc = '  <meta name="twitter:description" content="Learn about DailyCalcHubs, our mission to provide transparent, high-precision everyday financial, administrative, and travel calculation engines.">'

# 2. Mega Menu tab
$oldMegaTab = '            <span class="mega-cat-tab-title">Company</span>' + "`r`n" + '            <span class="mega-cat-tab-count">5</span>'
$newMegaTab = '            <span class="mega-cat-tab-title">About Us</span>' + "`r`n" + '            <span class="mega-cat-tab-count">4</span>'

# 3. Mega Menu Panel
$oldMegaPanel = '                  <div class="mega-panel-title">Company</div>' + "`r`n" + '                  <p class="mega-panel-desc">Company information and legal policies</p>' + "`r`n" + '                </div>' + "`r`n" + '              </div>' + "`r`n" + '              <a href="/about/" class="mega-panel-hub-btn">' + "`r`n" + '                <span>About DailyCalcHubs</span>'
$newMegaPanel = '                  <div class="mega-panel-title">About Us</div>' + "`r`n" + '                  <p class="mega-panel-desc">Company information and legal policies</p>' + "`r`n" + '                </div>' + "`r`n" + '              </div>' + "`r`n" + '              <a href="/about/" class="mega-panel-hub-btn">' + "`r`n" + '                <span>About Us</span>'

# 4. Header #aboutUsDropdown
$oldDropdown = @'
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
'@

$newDropdown = @'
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
'@

# 5. Breadcrumb & Badge
$oldBreadcrumb = '<span>Company Hub (About Us)</span>'
$newBreadcrumb = '<span>About Us</span>'

$oldBadge = '<div class="badge-pill"><i class="fas fa-building"></i> Company Hub &amp; Institutional Governance</div>'
$newBadge = '<div class="badge-pill"><i class="fas fa-circle-info"></i> Transparent Everyday Computation</div>'

# Check targets
$targets = @(
    @{ name = "Title"; old = $oldTitle; new = $newTitle },
    @{ name = "MetaDesc"; old = $oldMetaDesc; new = $newMetaDesc },
    @{ name = "OgTitle"; old = $oldOgTitle; new = $newOgTitle },
    @{ name = "OgDesc"; old = $oldOgDesc; new = $newOgDesc },
    @{ name = "TwTitle"; old = $oldTwTitle; new = $newTwTitle },
    @{ name = "TwDesc"; old = $oldTwDesc; new = $newTwDesc },
    @{ name = "MegaTab"; old = $oldMegaTab; new = $newMegaTab },
    @{ name = "MegaPanel"; old = $oldMegaPanel; new = $newMegaPanel },
    @{ name = "Dropdown"; old = $oldDropdown; new = $newDropdown },
    @{ name = "Breadcrumb"; old = $oldBreadcrumb; new = $newBreadcrumb },
    @{ name = "Badge"; old = $oldBadge; new = $newBadge }
)

foreach ($t in $targets) {
    if (-not $text.Contains($t.old)) {
        throw ("Target not found: {0}" -f $t.name)
    }
    $text = $text.Replace($t.old, $t.new)
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText('about/index.html', $text, $utf8NoBom)
Write-Output "Successfully updated about/index.html cleanly"
