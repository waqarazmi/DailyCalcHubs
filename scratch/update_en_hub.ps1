$ErrorActionPreference = "Stop"

$enPath = "about/index.html"
$content = [System.IO.File]::ReadAllText($enPath, [System.Text.Encoding]::UTF8)

$emDash = [System.Text.RegularExpressions.Regex]::Unescape("\u2014")

# 1. Update Title and Meta
$content = [System.Text.RegularExpressions.Regex]::Replace($content, '(?s)<title>.*?</title>', '<title>About DailyCalcHubs ' + $emDash + ' Company Hub, Principles &amp; Legal Governance</title>', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)

$content = [System.Text.RegularExpressions.Regex]::Replace($content, '<meta name="description" content=".*?">', '<meta name="description" content="Learn about DailyCalcHubs, our company mission, client-side engineering principles, and institutional governance. Access our official support desk, legal disclaimer, privacy policy, and terms of service.">')

$content = [System.Text.RegularExpressions.Regex]::Replace($content, '<meta property="og:title" content=".*?">', '<meta property="og:title" content="About DailyCalcHubs ' + $emDash + ' Company Hub, Principles &amp; Legal Governance">')

$content = [System.Text.RegularExpressions.Regex]::Replace($content, '<meta property="og:description" content=".*?">', '<meta property="og:description" content="Learn about DailyCalcHubs, our company mission, client-side engineering principles, and institutional governance. Access our official support desk, legal disclaimer, privacy policy, and terms of service.">')

$content = [System.Text.RegularExpressions.Regex]::Replace($content, '<meta name="twitter:title" content=".*?">', '<meta name="twitter:title" content="About DailyCalcHubs ' + $emDash + ' Company Hub, Principles &amp; Legal Governance">')

$content = [System.Text.RegularExpressions.Regex]::Replace($content, '<meta name="twitter:description" content=".*?">', '<meta name="twitter:description" content="Learn about DailyCalcHubs, our company mission, client-side engineering principles, and institutional governance. Access our official support desk, legal disclaimer, privacy policy, and terms of service.">')

# 2. Add CSS for Institutional Grid
$cssTarget = '    .tool-sub { font-size: 11.5px; color: var(--text-muted); }'
$institutionalCss = @"
    .tool-sub { font-size: 11.5px; color: var(--text-muted); }

    /* Institutional Hub Directory Cards */
    .institutional-grid {
      display: grid;
      grid-template-columns: repeat(2, 1fr);
      gap: 18px;
      margin: 24px 0 32px;
    }
    @media (max-width: 768px) {
      .institutional-grid {
        grid-template-columns: 1fr;
      }
    }
    .institutional-card {
      background: #ffffff;
      border: 1px solid #e2e8f0;
      border-radius: 14px;
      padding: 22px;
      display: flex;
      flex-direction: column;
      justify-content: space-between;
      transition: all 0.25s ease;
      text-decoration: none;
      box-shadow: 0 1px 3px rgba(0, 0, 0, 0.04);
    }
    .institutional-card:hover {
      transform: translateY(-2px);
      box-shadow: 0 10px 20px -3px rgba(0, 0, 0, 0.08), 0 4px 6px -4px rgba(0, 0, 0, 0.04);
      border-color: #0284c7;
    }
    .institutional-card-header {
      display: flex;
      align-items: center;
      gap: 14px;
      margin-bottom: 12px;
    }
    .institutional-card-icon {
      width: 44px;
      height: 44px;
      border-radius: 10px;
      display: flex;
      align-items: center;
      justify-content: center;
      font-size: 18px;
      flex-shrink: 0;
    }
    .institutional-card-title {
      font-size: 16.5px;
      font-weight: 700;
      color: #0f172a;
      line-height: 1.35;
    }
    .institutional-card-desc {
      font-size: 13.5px;
      color: #64748b;
      line-height: 1.6;
      margin-bottom: 16px;
      flex-grow: 1;
    }
    .institutional-card-cta {
      display: inline-flex;
      align-items: center;
      gap: 8px;
      font-size: 13.5px;
      font-weight: 600;
      color: #0284c7;
    }
    .institutional-card-cta i {
      font-size: 12px;
      transition: transform 0.2s ease;
    }
    .institutional-card:hover .institutional-card-cta i {
      transform: translateX(4px);
    }
    html[lang="ar"] .institutional-card:hover .institutional-card-cta i,
    [dir="rtl"] .institutional-card:hover .institutional-card-cta i {
      transform: translateX(-4px);
    }

    /* Night Mode Styling */
    html[data-theme="dark"] .institutional-card {
      background: #131b2e;
      border-color: #1e293b;
      box-shadow: 0 1px 3px rgba(0, 0, 0, 0.3);
    }
    html[data-theme="dark"] .institutional-card:hover {
      border-color: #38bdf8;
      box-shadow: 0 10px 20px -3px rgba(0, 0, 0, 0.5);
    }
    html[data-theme="dark"] .institutional-card-title {
      color: #f8fafc;
    }
    html[data-theme="dark"] .institutional-card-desc {
      color: #94a3b8;
    }
    html[data-theme="dark"] .institutional-card-cta {
      color: #38bdf8;
    }
"@

# Helper to normalize line breaks for safe replacement
function SafeReplace($text, $find, $repl, $label) {
    $normText = $text.Replace("`r`n", "`n")
    $normFind = $find.Replace("`r`n", "`n")
    $normRepl = $repl.Replace("`r`n", "`n")
    if (-not $normText.Contains($normFind)) {
        throw "Could not find target block for [$label]!"
    }
    return $normText.Replace($normFind, $normRepl)
}

$content = SafeReplace $content $cssTarget $institutionalCss "CSS"

# 3. Mega menu tab title & panel title
$oldTabTitle = '<span class="mega-cat-tab-title">About Us</span>'
$newTabTitle = '<span class="mega-cat-tab-title">Company</span>'
$content = SafeReplace $content $oldTabTitle $newTabTitle "TabTitle"

$oldPanelTitle = '<div class="mega-panel-title">About Us</div>'
$newPanelTitle = '<div class="mega-panel-title">Company</div>'
$content = SafeReplace $content $oldPanelTitle $newPanelTitle "PanelTitle"

# 4. Header dropdown label and items
$oldDropdown = @"
          <div class="nav-dropdown-item category-dropdown-item" id="aboutUsDropdown">
            <button type="button" class="nav-link-item nav-dropdown-btn active" aria-expanded="false" aria-haspopup="true">
              <span>About Us</span>
              <i class="fas fa-chevron-down nav-dropdown-arrow"></i>
            </button>
            <div class="category-dropdown-menu" role="menu">
              <a href="/about/" class="category-dropdown-link active" aria-current="page" role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">About Us</span>
              </a>
              <a href="/contact/" class="category-dropdown-link" role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Contact</span>
              </a>
              <a href="/disclaimer/" class="category-dropdown-link" role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Disclaimer</span>
              </a>
              <a href="/privacy-policy/" class="category-dropdown-link" role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Privacy Policy</span>
              </a>
              <a href="/terms/" class="category-dropdown-link" role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Terms of Use</span>
              </a>
            </div>
          </div>
"@

$newDropdown = @"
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
$content = SafeReplace $content $oldDropdown $newDropdown "Dropdown"

# 5. Mobile Drawer accordion item title
$oldMobAccTitle = '<span class="mobile-acc-title">About Us</span>'
$newMobAccTitle = '<span class="mobile-acc-title">Company</span>'
$content = SafeReplace $content $oldMobAccTitle $newMobAccTitle "MobAccTitle"

# 6. Breadcrumbs
$oldBreadcrumb = @"
  <section class="breadcrumbs-section">
    <div class="breadcrumbs-wrap">
      <a href="/"><i class="fas fa-home"></i> Home</a>
      <i class="fas fa-chevron-right" style="font-size: 10px;"></i>
      <span>About DailyCalcHubs</span>
    </div>
  </section>
"@

$newBreadcrumb = @"
  <section class="breadcrumbs-section">
    <div class="breadcrumbs-wrap">
      <a href="/"><i class="fas fa-home"></i> Home</a>
      <i class="fas fa-chevron-right" style="font-size: 10px;"></i>
      <span>Company Hub (About Us)</span>
    </div>
  </section>
"@
$content = SafeReplace $content $oldBreadcrumb $newBreadcrumb "Breadcrumb"

# 7. Hero Badge Pill
$oldHeroBadge = '<div class="badge-pill"><i class="fas fa-circle-info"></i> Transparent Everyday Computation</div>'
$newHeroBadge = '<div class="badge-pill"><i class="fas fa-building"></i> Company Hub &amp; Institutional Governance</div>'
$content = SafeReplace $content $oldHeroBadge $newHeroBadge "HeroBadge"

# 8. Institutional Cards Section to insert after "Our Approach"
$oldApproachEnd = @"
        <div class="pillar-box">
          <div class="pillar-icon"><i class="fas fa-eye"></i></div>
          <div class="pillar-title">Zero Dark Patterns</div>
          <div class="pillar-desc">No deceptive buttons, no forced sign-ups, and no paywalls. We provide clean, fast, mobile-friendly tools that deliver instant answers without obstruction.</div>
        </div>
      </div>
"@

$newInstitutionalSection = @"
        <div class="pillar-box">
          <div class="pillar-icon"><i class="fas fa-eye"></i></div>
          <div class="pillar-title">Zero Dark Patterns</div>
          <div class="pillar-desc">No deceptive buttons, no forced sign-ups, and no paywalls. We provide clean, fast, mobile-friendly tools that deliver instant answers without obstruction.</div>
        </div>
      </div>

      <h2><i class="fas fa-sitemap"></i> Institutional Governance &amp; Support Directory</h2>
      <p>DailyCalcHubs operates with strict architectural transparency and zero-storage user privacy. Navigate our specialized institutional departments, compliance standards, and official support channels below:</p>

      <div class="institutional-grid">
        <a href="/contact/" class="institutional-card">
          <div>
            <div class="institutional-card-header">
              <div class="institutional-card-icon" style="background: #e0f2fe; color: #0284c7; border: 1px solid #bae6fd;">
                <i class="fas fa-headset"></i>
              </div>
              <div class="institutional-card-title">Contact &amp; Support Desk</div>
            </div>
            <div class="institutional-card-desc">Direct communication channels, 1-business-day response SLA, ticket routing for computational discrepancies, technical support, and institutional inquiries.</div>
          </div>
          <div class="institutional-card-cta">
            <span>Contact Support Team</span>
            <i class="fas fa-arrow-right"></i>
          </div>
        </a>

        <a href="/disclaimer/" class="institutional-card">
          <div>
            <div class="institutional-card-header">
              <div class="institutional-card-icon" style="background: #fef3c7; color: #d97706; border: 1px solid #fde68a;">
                <i class="fas fa-scale-balanced"></i>
              </div>
              <div class="institutional-card-title">Legal &amp; Regulatory Disclaimer</div>
            </div>
            <div class="institutional-card-desc">Operational autonomy notices, regulatory boundaries regarding ZATCA, MHRSD, and SAMA frameworks, and formal disclaimers for non-binding informational planning.</div>
          </div>
          <div class="institutional-card-cta">
            <span>Read Legal Disclaimer</span>
            <i class="fas fa-arrow-right"></i>
          </div>
        </a>

        <a href="/privacy-policy/" class="institutional-card">
          <div>
            <div class="institutional-card-header">
              <div class="institutional-card-icon" style="background: #dcfce7; color: #16a34a; border: 1px solid #bbf7d0;">
                <i class="fas fa-shield-halved"></i>
              </div>
              <div class="institutional-card-title">Privacy Policy &amp; Data Security</div>
            </div>
            <div class="institutional-card-desc">Client-side local execution guarantees, zero-server-storage commitments, compliance with the Saudi Personal Data Protection Law (PDPL), and Google Consent Mode v2 integration.</div>
          </div>
          <div class="institutional-card-cta">
            <span>Review Privacy Policy</span>
            <i class="fas fa-arrow-right"></i>
          </div>
        </a>

        <a href="/terms/" class="institutional-card">
          <div>
            <div class="institutional-card-header">
              <div class="institutional-card-icon" style="background: #f3e8ff; color: #9333ea; border: 1px solid #e9d5ff;">
                <i class="fas fa-file-contract"></i>
              </div>
              <div class="institutional-card-title">Terms of Service &amp; Usage Rules</div>
            </div>
            <div class="institutional-card-desc">Acceptable use policies, platform availability warranties, intellectual property protections, algorithmic limitations, and user obligations.</div>
          </div>
          <div class="institutional-card-cta">
            <span>View Terms of Service</span>
            <i class="fas fa-arrow-right"></i>
          </div>
        </a>
      </div>
"@
$content = SafeReplace $content $oldApproachEnd $newInstitutionalSection "InstitutionalSection"

# Normalize back to CRLF
$content = $content.Replace("`r`n", "`n").Replace("`n", "`r`n")

# Save as UTF-8 without BOM
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($enPath, $content, $utf8NoBom)
Write-Output "Successfully updated about/index.html (English About Us Hub)"
