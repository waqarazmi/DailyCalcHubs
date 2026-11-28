$ErrorActionPreference = "Stop"

$arPath = "ar/about/index.html"
$content = [System.IO.File]::ReadAllText($arPath, [System.Text.Encoding]::UTF8)

function U($s) {
    return [System.Text.RegularExpressions.Regex]::Unescape($s)
}

# Arabic string definitions
$t_title = U("\u0645\u0631\u0643\u0632 \u0645\u0639\u0644\u0648\u0645\u0627\u062a \u0627\u0644\u0645\u0646\u0635\u0629 \u0648\u0627\u0644\u0633\u064a\u0627\u0633\u0627\u062a \u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629 | \u0639\u0646 \u0627\u0644\u0645\u0646\u0635\u0629 \u2014 DailyCalcHubs")
$t_desc  = U("\u062a\u0639\u0631\u0641 \u0639\u0644\u0649 \u0645\u0646\u0635\u0629 DailyCalcHubs\u060c \u0627\u0644\u0645\u0628\u0627\u062f\u0626 \u0627\u0644\u0647\u0646\u062f\u0633\u064a\u0629\u060c \u0633\u064a\u0627\u0633\u0629 \u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629 \u0648\u0623\u0645\u0627\u0646 \u0627\u0644\u0628\u064a\u0627\u0646\u0627\u062a\u060c \u0625\u062e\u0644\u0627\u0621 \u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629 \u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629\u060c \u0634\u0631\u0648\u0637 \u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645\u060c \u0648\u0642\u0646\u0648\u0627\u062a \u0627\u0644\u062f\u0639\u0645 \u0648\u0627\u0644\u062a\u0648\u0627\u0635\u0644.")

# 1. Update Title and Meta
$content = [System.Text.RegularExpressions.Regex]::Replace($content, '(?s)<title>.*?</title>', ('<title>' + $t_title + '</title>'), [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
$content = [System.Text.RegularExpressions.Regex]::Replace($content, '<meta name="description" content=".*?">', ('<meta name="description" content="' + $t_desc + '">'))
$content = [System.Text.RegularExpressions.Regex]::Replace($content, '<meta property="og:title" content=".*?">', ('<meta property="og:title" content="' + $t_title + '">'))
$content = [System.Text.RegularExpressions.Regex]::Replace($content, '<meta property="og:description" content=".*?">', ('<meta property="og:description" content="' + $t_desc + '">'))
$content = [System.Text.RegularExpressions.Regex]::Replace($content, '<meta name="twitter:title" content=".*?">', ('<meta name="twitter:title" content="' + $t_title + '">'))
$content = [System.Text.RegularExpressions.Regex]::Replace($content, '<meta name="twitter:description" content=".*?">', ('<meta name="twitter:description" content="' + $t_desc + '">'))

# Helper for exact replacement
function SafeReplace($text, $find, $repl, $label) {
    $normText = $text.Replace("`r`n", "`n")
    $normFind = $find.Replace("`r`n", "`n")
    $normRepl = $repl.Replace("`r`n", "`n")
    if (-not $normText.Contains($normFind)) {
        throw "Could not find target block for [$label]!"
    }
    return $normText.Replace($normFind, $normRepl)
}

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
$content = SafeReplace $content $cssTarget $institutionalCss "CSS"

# 3. Mega menu tab title & panel title & hub button
$oldMegaTab = '<button type="button" class="mega-cat-tab" role="tab" id="tab-about" aria-selected="false" aria-controls="panel-about" data-cat="about" tabindex="-1">' + "`r`n" +
'            <span class="mega-cat-icon-badge" style="background:#eef2ff; color:#4f46e5; border:1px solid #c7d2fe;">' + "`r`n" +
'              <i class="fas fa-building"></i>' + "`r`n" +
'            </span>' + "`r`n" +
'            <span class="mega-cat-tab-title">' + (U "\u0645\u0646 \u0646\u062d\u0646") + '</span>'

$newMegaTab = '<button type="button" class="mega-cat-tab" role="tab" id="tab-about" aria-selected="false" aria-controls="panel-about" data-cat="about" tabindex="-1">' + "`r`n" +
'            <span class="mega-cat-icon-badge" style="background:#eef2ff; color:#4f46e5; border:1px solid #c7d2fe;">' + "`r`n" +
'              <i class="fas fa-building"></i>' + "`r`n" +
'            </span>' + "`r`n" +
'            <span class="mega-cat-tab-title">' + (U "\u0639\u0646 \u0627\u0644\u0645\u0646\u0635\u0629") + '</span>'
$content = SafeReplace $content $oldMegaTab $newMegaTab "MegaTab"

$oldMegaPanel = '<div class="mega-category-panel" id="panel-about" role="tabpanel" aria-labelledby="tab-about">' + "`r`n" +
'            <div class="mega-panel-header">' + "`r`n" +
'              <div class="mega-panel-title-group">' + "`r`n" +
'                <span class="mega-cat-icon-badge" style="background:#eef2ff; color:#4f46e5; border:1px solid #c7d2fe; width:32px; height:32px; font-size:14px;">' + "`r`n" +
'                  <i class="fas fa-building"></i>' + "`r`n" +
'                </span>' + "`r`n" +
'                <div>' + "`r`n" +
'                  <div class="mega-panel-title">' + (U "\u0645\u0646 \u0646\u062d\u0646") + '</div>' + "`r`n" +
'                  <p class="mega-panel-desc">' + (U "\u0645\u0639\u0644\u0648\u0645\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0648\u0627\u0644\u0633\u064a\u0627\u0633\u0627\u062a \u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629") + '</p>' + "`r`n" +
'                </div>' + "`r`n" +
'              </div>' + "`r`n" +
'              <a href="/ar/about/" class="mega-panel-hub-btn">' + "`r`n" +
'                <span>' + (U "\u062d\u0648\u0644 \u0627\u0644\u0645\u0648\u0642\u0639") + '</span>' + "`r`n" +
'                <i class="fas fa-arrow-right"></i>'

$newMegaPanel = '<div class="mega-category-panel" id="panel-about" role="tabpanel" aria-labelledby="tab-about">' + "`r`n" +
'            <div class="mega-panel-header">' + "`r`n" +
'              <div class="mega-panel-title-group">' + "`r`n" +
'                <span class="mega-cat-icon-badge" style="background:#eef2ff; color:#4f46e5; border:1px solid #c7d2fe; width:32px; height:32px; font-size:14px;">' + "`r`n" +
'                  <i class="fas fa-building"></i>' + "`r`n" +
'                </span>' + "`r`n" +
'                <div>' + "`r`n" +
'                  <div class="mega-panel-title">' + (U "\u0639\u0646 \u0627\u0644\u0645\u0646\u0635\u0629") + '</div>' + "`r`n" +
'                  <p class="mega-panel-desc">' + (U "\u0645\u0639\u0644\u0648\u0645\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0648\u0627\u0644\u0633\u064a\u0627\u0633\u0627\u062a \u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629") + '</p>' + "`r`n" +
'                </div>' + "`r`n" +
'              </div>' + "`r`n" +
'              <a href="/ar/about/" class="mega-panel-hub-btn">' + "`r`n" +
'                <span>' + (U "\u0639\u0646 \u062f\u064a\u0644\u064a \u0643\u0627\u0644\u0643 \u0647\u0628\u0632") + '</span>' + "`r`n" +
'                <i class="fas fa-arrow-left"></i>'
$content = SafeReplace $content $oldMegaPanel $newMegaPanel "MegaPanel"

# 4. Header dropdown label and items
$oldDropdown = '<div class="nav-dropdown-item category-dropdown-item" id="aboutUsDropdown">' + "`r`n" +
'            <button type="button" class="nav-link-item nav-dropdown-btn active" aria-expanded="false" aria-haspopup="true">' + "`r`n" +
'              <span>' + (U "\u0645\u0646 \u0646\u062d\u0646") + '</span>' + "`r`n" +
'              <i class="fas fa-chevron-down nav-dropdown-arrow"></i>' + "`r`n" +
'            </button>' + "`r`n" +
'            <div class="category-dropdown-menu" role="menu">' + "`r`n" +
'              <a href="/ar/about/" class="category-dropdown-link active" aria-current="page" role="menuitem">' + "`r`n" +
'                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">' + (U "\u0645\u0646 \u0646\u062d\u0646") + '</span>' + "`r`n" +
'              </a>' + "`r`n" +
'              <a href="/ar/contact/" class="category-dropdown-link" role="menuitem">' + "`r`n" +
'                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">' + (U "\u0627\u062a\u0635\u0644 \u0628\u0646\u0627") + '</span>' + "`r`n" +
'              </a>' + "`r`n" +
'              <a href="/ar/disclaimer/" class="category-dropdown-link" role="menuitem">' + "`r`n" +
'                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">' + (U "\u0625\u062e\u0644\u0627\u0621 \u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629") + '</span>' + "`r`n" +
'              </a>' + "`r`n" +
'              <a href="/ar/privacy-policy/" class="category-dropdown-link" role="menuitem">' + "`r`n" +
'                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">' + (U "\u0633\u064a\u0627\u0633\u0629 \u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629") + '</span>' + "`r`n" +
'              </a>' + "`r`n" +
'              <a href="/ar/terms/" class="category-dropdown-link" role="menuitem">' + "`r`n" +
'                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">' + (U "\u0634\u0631\u0648\u0637 \u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645") + '</span>' + "`r`n" +
'              </a>' + "`r`n" +
'            </div>' + "`r`n" +
'          </div>'

$newDropdown = '<div class="nav-dropdown-item category-dropdown-item" id="aboutUsDropdown">' + "`r`n" +
'            <button type="button" class="nav-link-item nav-dropdown-btn active" aria-expanded="false" aria-haspopup="true">' + "`r`n" +
'              <span>' + (U "\u0639\u0646 \u0627\u0644\u0645\u0646\u0635\u0629") + '</span>' + "`r`n" +
'              <i class="fas fa-chevron-down nav-dropdown-arrow"></i>' + "`r`n" +
'            </button>' + "`r`n" +
'            <div class="category-dropdown-menu" role="menu">' + "`r`n" +
'              <a href="/ar/about/" class="category-dropdown-link active" aria-current="page" role="menuitem">' + "`r`n" +
'                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">' + (U "\u0639\u0646 \u062f\u064a\u0644\u064a \u0643\u0627\u0644\u0643 \u0647\u0628\u0632") + '</span>' + "`r`n" +
'              </a>' + "`r`n" +
'              <a href="/ar/contact/" class="category-dropdown-link" role="menuitem">' + "`r`n" +
'                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">' + (U "\u0627\u062a\u0635\u0644 \u0628\u0646\u0627 \u0648\u0627\u0644\u062f\u0639\u0645") + '</span>' + "`r`n" +
'              </a>' + "`r`n" +
'              <a href="/ar/disclaimer/" class="category-dropdown-link" role="menuitem">' + "`r`n" +
'                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">' + (U "\u0625\u062e\u0644\u0627\u0621 \u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629") + '</span>' + "`r`n" +
'              </a>' + "`r`n" +
'              <a href="/ar/privacy-policy/" class="category-dropdown-link" role="menuitem">' + "`r`n" +
'                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">' + (U "\u0633\u064a\u0627\u0633\u0629 \u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629") + '</span>' + "`r`n" +
'              </a>' + "`r`n" +
'              <a href="/ar/terms/" class="category-dropdown-link" role="menuitem">' + "`r`n" +
'                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">' + (U "\u0634\u0631\u0648\u0637 \u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645") + '</span>' + "`r`n" +
'              </a>' + "`r`n" +
'            </div>' + "`r`n" +
'          </div>'
$content = SafeReplace $content $oldDropdown $newDropdown "Dropdown"

# 5. Mobile Drawer accordion item title
$oldMobAcc = '<div class="mobile-accordion-item" data-cat="about">' + "`r`n" +
'              <button type="button" class="mobile-accordion-header" aria-expanded="false">' + "`r`n" +
'                <div class="mobile-acc-title-group">' + "`r`n" +
'                  <span class="mobile-acc-icon" style="background:#eef2ff; color:#4f46e5; border:1px solid #c7d2fe;">' + "`r`n" +
'                    <i class="fas fa-building"></i>' + "`r`n" +
'                  </span>' + "`r`n" +
'                  <span class="mobile-acc-title">' + (U "\u0645\u0646 \u0646\u062d\u0646") + '</span>'

$newMobAcc = '<div class="mobile-accordion-item" data-cat="about">' + "`r`n" +
'              <button type="button" class="mobile-accordion-header" aria-expanded="false">' + "`r`n" +
'                <div class="mobile-acc-title-group">' + "`r`n" +
'                  <span class="mobile-acc-icon" style="background:#eef2ff; color:#4f46e5; border:1px solid #c7d2fe;">' + "`r`n" +
'                    <i class="fas fa-building"></i>' + "`r`n" +
'                  </span>' + "`r`n" +
'                  <span class="mobile-acc-title">' + (U "\u0639\u0646 \u0627\u0644\u0645\u0646\u0635\u0629") + '</span>'
$content = SafeReplace $content $oldMobAcc $newMobAcc "MobAcc"

# 6. Breadcrumbs
$oldBreadcrumb = '<section class="breadcrumbs-section">' + "`r`n" +
'    <div class="breadcrumbs-wrap">' + "`r`n" +
'      <a href="/ar/"><i class="fas fa-home"></i> ' + (U "\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629") + '</a>' + "`r`n" +
'      <i class="fas fa-chevron-left" style="font-size: 10px;"></i>' + "`r`n" +
'      <span>' + (U "\u0645\u0646 \u0646\u062d\u0646") + '</span>' + "`r`n" +
'    </div>' + "`r`n" +
'  </section>'

$newBreadcrumb = '<section class="breadcrumbs-section">' + "`r`n" +
'    <div class="breadcrumbs-wrap">' + "`r`n" +
'      <a href="/ar/"><i class="fas fa-home"></i> ' + (U "\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629") + '</a>' + "`r`n" +
'      <i class="fas fa-chevron-left" style="font-size: 10px;"></i>' + "`r`n" +
'      <span>' + (U "\u0645\u0631\u0643\u0632 \u0627\u0644\u0645\u0646\u0635\u0629 (\u0645\u0646 \u0646\u062d\u0646)") + '</span>' + "`r`n" +
'    </div>' + "`r`n" +
'  </section>'
$content = SafeReplace $content $oldBreadcrumb $newBreadcrumb "Breadcrumb"

# 7. Hero Section
$oldHero = '<section class="page-hero">' + "`r`n" +
'    <div class="hero-content">' + "`r`n" +
'      <div class="badge-pill"><i class="fas fa-circle-info"></i> ' + (U "\u0645\u0646\u0635\u0629 \u0627\u0644\u062d\u0648\u0633\u0628\u0629 \u0627\u0644\u064a\u0648\u0645\u064a\u0629 \u0627\u0644\u0634\u0641\u0627\u0641\u0629") + '</div>' + "`r`n" +
'      <h1>' + (U "\u0645\u0646 \u0646\u062d\u0646") + '</h1>' + "`r`n" +
'      <p>' + (U "\u0645\u062d\u0631\u0643\u0627\u062a \u062d\u0633\u0627\u0628\u064a\u0629 \u062f\u0642\u064a\u0642\u0629 \u0645\u0635\u0645\u0645\u0629 \u0644\u062a\u0628\u0633\u064a\u0637 \u0627\u0644\u0642\u0631\u0627\u0631\u0627\u062a \u0627\u0644\u0645\u0627\u0644\u064a\u0629 \u0648\u0627\u0644\u0625\u062f\u0627\u0631\u064a\u0629 \u0648\u0627\u0644\u0645\u0639\u064a\u0634\u064a\u0629 \u0644\u0644\u0645\u0642\u064a\u0645\u064a\u0646 \u0648\u0627\u0644\u0645\u0648\u0627\u0637\u0646\u064a\u0646 \u0648\u0627\u0644\u0623\u0633\u0631 \u0641\u064a \u0627\u0644\u0645\u0645\u0644\u0643\u0629 \u0627\u0644\u0639\u0631\u0628\u064a\u0629 \u0627\u0644\u0633\u0639\u0648\u062f\u064a\u0629 \u0648\u062f\u0648\u0644 \u0627\u0644\u062e\u0644\u064a\u062c \u0627\u0644\u0639\u0631\u0628\u064a.") + '</p>' + "`r`n" +
'    </div>' + "`r`n" +
'  </section>'

$newHero = '<section class="page-hero">' + "`r`n" +
'    <div class="hero-content">' + "`r`n" +
'      <div class="badge-pill"><i class="fas fa-building"></i> ' + (U "\u0627\u0644\u0645\u0631\u0643\u0632 \u0627\u0644\u062a\u0639\u0631\u064a\u0641\u064a \u0648\u0627\u0644\u062d\u0648\u0643\u0645\u0629 \u0627\u0644\u0645\u0624\u0633\u0633\u064a\u0629") + '</div>' + "`r`n" +
'      <h1>' + (U "\u0639\u0646 \u0645\u0646\u0635\u0629 \u062f\u064a\u0644\u064a \u0643\u0627\u0644\u0643 \u0647\u0628\u0632") + '</h1>' + "`r`n" +
'      <p>' + (U "\u0627\u0644\u0645\u0631\u0643\u0632 \u0627\u0644\u062a\u0648\u062c\u064a\u0647\u064a \u0627\u0644\u0634\u0627\u0645\u0644 \u0644\u0645\u0646\u0635\u0629 DailyCalcHubs: \u0627\u0644\u0645\u0628\u0627\u062f\u0626 \u0627\u0644\u0647\u0646\u062f\u0633\u064a\u0629\u060c \u0645\u0639\u0627\u064a\u064a\u0631 \u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629 \u0627\u0644\u0635\u0627\u0631\u0645\u0629\u060c \u0648\u062f\u0644\u064a\u0644 \u0627\u0644\u0648\u0635\u0648\u0644 \u0627\u0644\u0645\u0628\u0627\u0634\u0631 \u0625\u0644\u0649 \u0633\u064a\u0627\u0633\u0627\u062a\u0646\u0627 \u0627\u0644\u0645\u0624\u0633\u0633\u064a\u0629 \u0648\u0642\u0646\u0648\u0627\u062a \u0627\u0644\u062f\u0639\u0645 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629.") + '</p>' + "`r`n" +
'    </div>' + "`r`n" +
'  </section>'
$content = SafeReplace $content $oldHero $newHero "Hero"

# 8. Institutional Cards Section in Arabic (Using index positioning after fa-eye pillar)
$marker = '<div class="pillar-icon"><i class="fas fa-eye"></i></div>'
$idx = $content.IndexOf($marker)
if ($idx -lt 0) {
    throw "Could not find pillar fa-eye in $arPath"
}

$marker2 = "</div>`r`n      </div>"
$divEnd = $content.IndexOf($marker2, $idx)
if ($divEnd -lt 0) {
    $marker2 = "</div>`n      </div>"
    $divEnd = $content.IndexOf($marker2, $idx)
}
if ($divEnd -lt 0) {
    throw "Could not find pillar grid end in $arPath"
}

$insertPos = $divEnd + $marker2.Length

$s_dirTitle = U("\u062f\u0644\u064a\u0644 \u0627\u0644\u0633\u064a\u0627\u0633\u0627\u062a \u0648\u0627\u0644\u062e\u062f\u0645\u0627\u062a \u0627\u0644\u0645\u0624\u0633\u0633\u064a\u0629")
$s_dirLead  = U("\u062a\u0639\u062a\u0645\u062f \u0645\u0646\u0635\u0629 DailyCalcHubs \u0623\u0639\u0644\u0649 \u0645\u0639\u0627\u064a\u064a\u0631 \u0627\u0644\u0634\u0641\u0627\u0641\u064a\u0629 \u0627\u0644\u0645\u0624\u0633\u0633\u064a\u0629 \u0648\u062d\u0645\u0627\u064a\u0629 \u0628\u064a\u0627\u0646\u0627\u062a \u0627\u0644\u0645\u0633\u062a\u062e\u062f\u0645\u064a\u0646. \u064a\u0645\u0643\u0646\u0643 \u0627\u0644\u0627\u0637\u0644\u0627\u0639 \u0639\u0644\u0649 \u0623\u0642\u0633\u0627\u0645\u0646\u0627 \u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629 \u0648\u0627\u0644\u0625\u062f\u0627\u0631\u064a\u0629 \u0627\u0644\u0645\u062a\u062e\u0635\u0635\u0629 \u0648\u0642\u0646\u0648\u0627\u062a \u0627\u0644\u062f\u0639\u0645 \u0627\u0644\u0645\u0639\u062a\u0645\u062f\u0629 \u0639\u0628\u0631 \u0627\u0644\u0631\u0648\u0627\u0628\u0637 \u0627\u0644\u0645\u0628\u0627\u0634\u0631\u0629 \u0627\u0644\u062a\u0627\u0644\u064a\u0629:")

$c1_title = U("\u0645\u0631\u0643\u0632 \u0627\u0644\u062f\u0639\u0645 \u0648\u0627\u0644\u062a\u0648\u0627\u0635\u0644 \u0627\u0644\u0645\u0624\u0633\u0633\u064a")
$c1_desc  = U("\u0642\u0646\u0648\u0627\u062a \u0627\u0644\u062a\u0648\u0627\u0635\u0644 \u0627\u0644\u0645\u0628\u0627\u0634\u0631\u0629\u060c \u0627\u062a\u0641\u0627\u0642\u064a\u0629 \u0645\u0633\u062a\u0648\u0649 \u0627\u0644\u062e\u062f\u0645\u0629 (SLA) \u0644\u0644\u0631\u062f \u062e\u0644\u0627\u0644 \u064a\u0648\u0645 \u0639\u0645\u0644\u060c \u0648\u062a\u0648\u062c\u064a\u0647 \u0627\u0644\u0627\u0633\u062a\u0641\u0633\u0627\u0631\u0627\u062a \u0627\u0644\u0641\u0646\u064a\u0629 \u0648\u062d\u0627\u0644\u0627\u062a \u0627\u0644\u062a\u062f\u0642\u064a\u0642 \u0627\u0644\u0628\u0631\u0645\u062c\u064a \u0648\u0627\u0644\u0634\u0631\u0627\u0643\u0627\u062a.")
$c1_cta   = U("\u062a\u0648\u0627\u0635\u0644 \u0645\u0639 \u0641\u0631\u064a\u0642 \u0627\u0644\u062f\u0639\u0645")

$c2_title = U("\u0625\u062e\u0644\u0627\u0621 \u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629 \u0648\u0627\u0644\u062d\u062f\u0648\u062f \u0627\u0644\u0646\u0638\u0627\u0645\u064a\u0629")
$c2_desc  = U("\u0627\u0633\u062a\u0642\u0644\u0627\u0644\u064a\u0629 \u0627\u0644\u0645\u0646\u0635\u0629 \u0627\u0644\u0628\u0631\u0645\u062c\u064a\u0629\u060c \u0627\u0644\u062d\u062f\u0648\u062f \u0627\u0644\u0646\u0638\u0627\u0645\u064a\u0629 \u0644\u0642\u0631\u0627\u0631\u0627\u062a ZATCA \u0648\u0627\u0644\u0645\u0648\u0627\u0631\u062f \u0627\u0644\u0628\u0634\u0631\u064a\u0629\u060c \u0648\u0625\u0634\u0639\u0627\u0631 \u0627\u0644\u062a\u0642\u062f\u064a\u0631 \u0627\u0644\u062a\u062e\u0637\u064a\u0637\u064a \u0648\u0627\u0644\u062a\u0639\u0644\u064a\u0645\u064a \u063a\u064a\u0631 \u0627\u0644\u0645\u0644\u0632\u0645 \u0642\u0627\u0646\u0648\u0646\u064a\u0627\u064b.")
$c2_cta   = U("\u0642\u0631\u0627\u0621\u0629 \u0625\u062e\u0644\u0627\u0621 \u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629")

$c3_title = U("\u0633\u064a\u0627\u0633\u0629 \u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629 \u0648\u0623\u0645\u0627\u0646 \u0627\u0644\u0628\u064a\u0627\u0646\u0627\u062a")
$c3_desc  = U("\u0627\u0644\u0645\u0639\u0627\u0644\u062c\u0629 \u0627\u0644\u0645\u062d\u0644\u064a\u0629 \u0627\u0644\u0635\u0641\u0631\u064a\u0629 \u0628\u062f\u0648\u0646 \u062a\u062e\u0632\u064a\u0646 \u0633\u062d\u0627\u0628\u064a\u060c \u0627\u0644\u0627\u0645\u062a\u062b\u0627\u0644 \u0627\u0644\u062a\u0627\u0645 \u0644\u0646\u0638\u0627\u0645 \u062d\u0645\u0627\u064a\u0629 \u0627\u0644\u0628\u064a\u0627\u0646\u0627\u062a \u0627\u0644\u0634\u062e\u0635\u064a\u0629 \u0627\u0644\u0633\u0639\u0648\u062f\u064a (PDPL)\u060c \u0648\u0648\u0636\u0639 \u0645\u0648\u0627\u0641\u0642\u0629 Google v2.")
$c3_cta   = U("\u0645\u0631\u0627\u062c\u0639\u0629 \u0633\u064a\u0627\u0633\u0629 \u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629")

$c4_title = U("\u0634\u0631\u0648\u0637 \u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645 \u0648\u0627\u0644\u0636\u0648\u0627\u0628\u0637 \u0627\u0644\u062a\u0634\u063a\u064a\u0644\u064a\u0629")
$c4_desc  = U("\u0634\u0631\u0648\u0637 \u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645 \u0627\u0644\u0645\u0642\u0628\u0648\u0644 \u0644\u0644\u0645\u0646\u0635\u0629\u060c \u062d\u0645\u0627\u064a\u0629 \u0627\u0644\u0645\u0644\u0643\u064a\u0629 \u0627\u0644\u0641\u0643\u0631\u064a\u0629\u060c \u0648\u062a\u062d\u062f\u064a\u062f \u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629 \u0627\u0644\u062a\u0634\u063a\u064a\u0644\u064a\u0629 \u0644\u0644\u0646\u0645\u0627\u0630\u062c \u0627\u0644\u0631\u064a\u0627\u0636\u064a\u0629 \u0648\u0627\u0644\u062a\u062d\u062f\u064a\u062b\u0627\u062a \u0627\u0644\u0628\u0631\u0645\u062c\u064a\u0629.")
$c4_cta   = U("\u0639\u0631\u0636 \u0634\u0631\u0648\u0637 \u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645")

$cardsBlock = @"


      <h2><i class="fas fa-sitemap"></i> $s_dirTitle</h2>
      <p>$s_dirLead</p>

      <div class="institutional-grid">
        <a href="/ar/contact/" class="institutional-card">
          <div>
            <div class="institutional-card-header">
              <div class="institutional-card-icon" style="background: #e0f2fe; color: #0284c7; border: 1px solid #bae6fd;">
                <i class="fas fa-headset"></i>
              </div>
              <div class="institutional-card-title">$c1_title</div>
            </div>
            <div class="institutional-card-desc">$c1_desc</div>
          </div>
          <div class="institutional-card-cta">
            <span>$c1_cta</span>
            <i class="fas fa-arrow-left"></i>
          </div>
        </a>

        <a href="/ar/disclaimer/" class="institutional-card">
          <div>
            <div class="institutional-card-header">
              <div class="institutional-card-icon" style="background: #fef3c7; color: #d97706; border: 1px solid #fde68a;">
                <i class="fas fa-scale-balanced"></i>
              </div>
              <div class="institutional-card-title">$c2_title</div>
            </div>
            <div class="institutional-card-desc">$c2_desc</div>
          </div>
          <div class="institutional-card-cta">
            <span>$c2_cta</span>
            <i class="fas fa-arrow-left"></i>
          </div>
        </a>

        <a href="/ar/privacy-policy/" class="institutional-card">
          <div>
            <div class="institutional-card-header">
              <div class="institutional-card-icon" style="background: #dcfce7; color: #16a34a; border: 1px solid #bbf7d0;">
                <i class="fas fa-shield-halved"></i>
              </div>
              <div class="institutional-card-title">$c3_title</div>
            </div>
            <div class="institutional-card-desc">$c3_desc</div>
          </div>
          <div class="institutional-card-cta">
            <span>$c3_cta</span>
            <i class="fas fa-arrow-left"></i>
          </div>
        </a>

        <a href="/ar/terms/" class="institutional-card">
          <div>
            <div class="institutional-card-header">
              <div class="institutional-card-icon" style="background: #f3e8ff; color: #9333ea; border: 1px solid #e9d5ff;">
                <i class="fas fa-file-contract"></i>
              </div>
              <div class="institutional-card-title">$c4_title</div>
            </div>
            <div class="institutional-card-desc">$c4_desc</div>
          </div>
          <div class="institutional-card-cta">
            <span>$c4_cta</span>
            <i class="fas fa-arrow-left"></i>
          </div>
        </a>
      </div>
"@

$content = $content.Substring(0, $insertPos) + $cardsBlock + $content.Substring($insertPos)

# Normalize back to CRLF
$content = $content.Replace("`r`n", "`n").Replace("`n", "`r`n")

# Save as UTF-8 without BOM
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($arPath, $content, $utf8NoBom)
Write-Output "Successfully updated ar/about/index.html (Arabic About Us Hub)"
