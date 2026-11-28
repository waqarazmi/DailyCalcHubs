$ErrorActionPreference = "Stop"

$text = [System.IO.File]::ReadAllText('about/index.html', [System.Text.Encoding]::UTF8)

$emDash = [System.Text.RegularExpressions.Regex]::Unescape("\u2014")

$replaces = @(
    @{
        old = ('  <title>About DailyCalcHubs {0} Company Hub, Principles &amp; Legal Governance</title>' -f $emDash)
        new = ('  <title>About DailyCalcHubs {0} Precision Everyday Financial &amp; Utility Calculators</title>' -f $emDash)
    },
    @{
        old = '  <meta name="description" content="Learn about DailyCalcHubs, our company mission, client-side engineering principles, and institutional governance. Access our official support desk, legal disclaimer, privacy policy, and terms of service.">'
        new = '  <meta name="description" content="Learn about DailyCalcHubs, our mission to simplify everyday finance, remittance, salary, Iqama, and travel calculations for Gulf expatriates and global households.">'
    },
    @{
        old = ('  <meta property="og:title" content="About DailyCalcHubs {0} Company Hub, Principles &amp; Legal Governance">' -f $emDash)
        new = ('  <meta property="og:title" content="About DailyCalcHubs {0} Precision Everyday Financial &amp; Utility Calculators">' -f $emDash)
    },
    @{
        old = '  <meta property="og:description" content="Learn about DailyCalcHubs, our company mission, client-side engineering principles, and institutional governance. Access our official support desk, legal disclaimer, privacy policy, and terms of service.">'
        new = '  <meta property="og:description" content="Learn about DailyCalcHubs, our mission to provide transparent, high-precision everyday financial, administrative, and travel calculation engines.">'
    },
    @{
        old = ('  <meta name="twitter:title" content="About DailyCalcHubs {0} Company Hub, Principles &amp; Legal Governance">' -f $emDash)
        new = ('  <meta name="twitter:title" content="About DailyCalcHubs {0} Precision Everyday Financial &amp; Utility Calculators">' -f $emDash)
    },
    @{
        old = '  <meta name="twitter:description" content="Learn about DailyCalcHubs, our company mission, client-side engineering principles, and institutional governance. Access our official support desk, legal disclaimer, privacy policy, and terms of service.">'
        new = '  <meta name="twitter:description" content="Learn about DailyCalcHubs, our mission to provide transparent, high-precision everyday financial, administrative, and travel calculation engines.">'
    },
    @{
        old = '<span class="mega-cat-tab-title">Company</span>'
        new = '<span class="mega-cat-tab-title">About Us</span>'
    },
    @{
        old = '<div class="mega-panel-title">Company</div>'
        new = '<div class="mega-panel-title">About Us</div>'
    },
    @{
        old = '<span>Company Hub (About Us)</span>'
        new = '<span>About Us</span>'
    },
    @{
        old = '<div class="badge-pill"><i class="fas fa-building"></i> Company Hub &amp; Institutional Governance</div>'
        new = '<div class="badge-pill"><i class="fas fa-circle-info"></i> Transparent Everyday Computation</div>'
    }
)

foreach ($r in $replaces) {
    if (-not $text.Contains($r.old)) {
        throw ("Not found: {0}" -f $r.old)
    }
    $text = $text.Replace($r.old, $r.new)
}

# Update tab-about count (it's the only count 5 inside tab-about)
$idxTabAbout = $text.IndexOf('id="tab-about"')
if ($idxTabAbout -ge 0) {
    $idxCount = $text.IndexOf('<span class="mega-cat-tab-count">5</span>', $idxTabAbout)
    if ($idxCount -ge 0 -and $idxCount -lt $idxTabAbout + 300) {
        $text = $text.Substring(0, $idxCount) + '<span class="mega-cat-tab-count">4</span>' + $text.Substring($idxCount + 41)
    } else {
        throw "tab-about count 5 not found in range"
    }
} else {
    throw "tab-about not found"
}

# Update panel-about hub button text
$idxPanelAbout = $text.IndexOf('id="panel-about"')
if ($idxPanelAbout -ge 0) {
    $idxBtnText = $text.IndexOf('<span>About DailyCalcHubs</span>', $idxPanelAbout)
    if ($idxBtnText -ge 0 -and $idxBtnText -lt $idxPanelAbout + 600) {
        $text = $text.Substring(0, $idxBtnText) + '<span>About Us</span>' + $text.Substring($idxBtnText + 32)
    } else {
        throw "panel-about hub button not found in range"
    }
} else {
    throw "panel-about not found"
}

# Update header #aboutUsDropdown block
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

if (-not $text.Contains($oldDropdown)) {
    throw "oldDropdown not found in about/index.html"
}

$text = $text.Replace($oldDropdown, $newDropdown)

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText('about/index.html', $text, $utf8NoBom)
Write-Output "Successfully updated about/index.html with pristine precision"
