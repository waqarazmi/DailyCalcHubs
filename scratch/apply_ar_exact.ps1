$ErrorActionPreference = "Stop"

$text = [System.IO.File]::ReadAllText('ar/about/index.html', [System.Text.Encoding]::UTF8)

$emDash = [System.Text.RegularExpressions.Regex]::Unescape("\u2014")

# Arabic unicode strings
$u_oldTitleAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0631\u0643\u0632 \u0645\u0639\u0644\u0648\u0645\u0627\u062a \u0627\u0644\u0645\u0646\u0635\u0629 \u0648\u0627\u0644\u0633\u064a\u0627\u0633\u0627\u062a \u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629 | \u0639\u0646 \u0627\u0644\u0645\u0646\u0635\u0629")
$u_newTitleAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646 \u0646\u062d\u0646 | DailyCalcHubs {0} \u0645\u062d\u0631\u0643\u0627\u062a \u0627\u0644\u062d\u0633\u0627\u0628\u0627\u062a \u0627\u0644\u0645\u0627\u0644\u064a\u0629 \u0648\u0627\u0644\u064a\u0648\u0645\u064a\u0629 \u0627\u0644\u062f\u0642\u064a\u0642\u0629" -f $emDash)

$u_oldDescAr = [System.Text.RegularExpressions.Regex]::Unescape("\u062a\u0639\u0631\u0641 \u0639\u0644\u0649 \u0645\u0646\u0635\u0629 DailyCalcHubs\u060c \u0627\u0644\u0645\u0628\u0627\u062f\u0626 \u0627\u0644\u0647\u0646\u062f\u0633\u064a\u0629\u060c \u0633\u064a\u0627\u0633\u0629 \u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629 \u0648\u0623\u0645\u0627\u0646 \u0627\u0644\u0628\u064a\u0627\u0646\u0627\u062a\u060c \u0625\u062e\u0644\u0627\u0621 \u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629 \u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629\u060c \u0634\u0631\u0648\u0637 \u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645\u060c \u0648\u0642\u0646\u0648\u0627\u062a \u0627\u0644\u062f\u0639\u0645 \u0648\u0627\u0644\u062a\u0648\u0627\u0635\u0644.")
$u_newDescAr = [System.Text.RegularExpressions.Regex]::Unescape("\u062a\u0639\u0631\u0641 \u0639\u0644\u0649 \u0645\u0646\u0635\u0629 DailyCalcHubs\u060c \u0648\u0631\u0633\u0627\u0644\u062a\u0646\u0627 \u0641\u064a \u062a\u0628\u0633\u064a\u0637 \u0627\u0644\u0642\u0631\u0627\u0631\u0627\u062a \u0627\u0644\u0645\u0627\u0644\u064a\u0629 \u0648\u0627\u0644\u0625\u062f\u0627\u0631\u064a\u0629 \u0648\u0627\u0644\u0645\u0639\u064a\u0634\u064a\u0629 \u0644\u0644\u0645\u0642\u064a\u0645\u064a\u0646 \u0648\u0627\u0644\u0645\u0648\u0627\u0637\u0646\u064a\u0646 \u0641\u064a \u0627\u0644\u0645\u0645\u0644\u0643\u0629 \u0627\u0644\u0639\u0631\u0628\u064a\u0629 \u0627\u0644\u0633\u0639\u0648\u062f\u064a\u0629 \u0648\u062f\u0648\u0644 \u0627\u0644\u062e\u0644\u064a\u062c \u0627\u0644\u0639\u0631\u0628\u064a \u0639\u0628\u0631 \u0623\u062f\u0648\u0627\u062a \u062d\u0627\u0633\u0648\u0628\u064a\u0629 \u062f\u0642\u064a\u0642\u0629 \u0648\u0633\u0631\u064a\u0639\u0629.")

$oldTitleTag = ('  <title>{0} {1} DailyCalcHubs</title>' -f $u_oldTitleAr, $emDash)
$newTitleTag = ('  <title>{0}</title>' -f $u_newTitleAr)

$oldMetaDescTag = ('  <meta name="description" content="{0}">' -f $u_oldDescAr)
$newMetaDescTag = ('  <meta name="description" content="{0}">' -f $u_newDescAr)

$oldOgTitleTag = ('  <meta property="og:title" content="{0} {1} DailyCalcHubs">' -f $u_oldTitleAr, $emDash)
$newOgTitleTag = ('  <meta property="og:title" content="{0}">' -f $u_newTitleAr)

$oldOgDescTag = ('  <meta property="og:description" content="{0}">' -f $u_oldDescAr)
$newOgDescTag = ('  <meta property="og:description" content="{0}">' -f $u_newDescAr)

$oldTwTitleTag = ('  <meta name="twitter:title" content="{0} {1} DailyCalcHubs">' -f $u_oldTitleAr, $emDash)
$newTwTitleTag = ('  <meta name="twitter:title" content="{0}">' -f $u_newTitleAr)

$oldTwDescTag = ('  <meta name="twitter:description" content="{0}">' -f $u_oldDescAr)
$newTwDescTag = ('  <meta name="twitter:description" content="{0}">' -f $u_newDescAr)

# Mega Tab
$u_alManassa = [System.Text.RegularExpressions.Regex]::Unescape("\u0639\u0646 \u0627\u0644\u0645\u0646\u0635\u0629")
$u_minNahnu = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646 \u0646\u062d\u0646")

$oldMegaTab = ('<span class="mega-cat-tab-title">{0}</span>`r`n            <span class="mega-cat-tab-count">5</span>' -f $u_alManassa)
$newMegaTab = ('<span class="mega-cat-tab-title">{0}</span>`r`n            <span class="mega-cat-tab-count">4</span>' -f $u_minNahnu)

# Mega Panel
$u_hubOldBtn = [System.Text.RegularExpressions.Regex]::Unescape("\u0639\u0646 \u062f\u064a\u0644\u064a \u0643\u0627\u0644\u0643 \u0647\u0628\u0632")
$u_hubDescAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0639\u0644\u0648\u0645\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0648\u0627\u0644\u0633\u064a\u0627\u0633\u0627\u062a \u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629")

$oldMegaPanel = ('<div class="mega-panel-title">{0}</div>`r`n                  <p class="mega-panel-desc">{1}</p>`r`n                </div>`r`n              </div>`r`n              <a href="/ar/about/" class="mega-panel-hub-btn">`r`n                <span>{2}</span>' -f $u_alManassa, $u_hubDescAr, $u_hubOldBtn)
$newMegaPanel = ('<div class="mega-panel-title">{0}</div>`r`n                  <p class="mega-panel-desc">{1}</p>`r`n                </div>`r`n              </div>`r`n              <a href="/ar/about/" class="mega-panel-hub-btn">`r`n                <span>{0}</span>' -f $u_minNahnu, $u_hubDescAr)

# Mobile Accordion
$oldMobileAcc = ('<span class="mobile-acc-title">{0}</span>' -f $u_alManassa)
$newMobileAcc = ('<span class="mobile-acc-title">{0}</span>' -f $u_minNahnu)

# Breadcrumbs
$u_oldBread = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0631\u0643\u0632 \u0627\u0644\u0645\u0646\u0635\u0629 (\u0645\u0646 \u0646\u062d\u0646)")
$oldBreadcrumb = ('<span>{0}</span>' -f $u_oldBread)
$newBreadcrumb = ('<span>{0}</span>' -f $u_minNahnu)

# Page Hero
$u_oldBadge = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u0645\u0631\u0643\u0632 \u0627\u0644\u062a\u0639\u0631\u064a\u0641\u064a \u0648\u0627\u0644\u062d\u0648\u0643\u0645\u0629 \u0627\u0644\u0645\u0624\u0633\u0633\u064a\u0629")
$u_newBadge = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646\u0635\u0629 \u0627\u0644\u062d\u0648\u0633\u0628\u0629 \u0627\u0644\u064a\u0648\u0645\u064a\u0629 \u0627\u0644\u0634\u0641\u0627\u0641\u0629")

$oldBadge = ('<div class="badge-pill"><i class="fas fa-building"></i> {0}</div>' -f $u_oldBadge)
$newBadge = ('<div class="badge-pill"><i class="fas fa-circle-info"></i> {0}</div>' -f $u_newBadge)

$u_oldHeading = [System.Text.RegularExpressions.Regex]::Unescape("\u0639\u0646 \u0645\u0646\u0635\u0629 \u062f\u064a\u0644\u064a \u0643\u0627\u0644\u0643 \u0647\u0628\u0632")
$oldHeading = ('<h1>{0}</h1>' -f $u_oldHeading)
$newHeading = ('<h1>{0}</h1>' -f $u_minNahnu)

$targets = @(
    @{ name = "Title"; old = $oldTitleTag; new = $newTitleTag },
    @{ name = "MetaDesc"; old = $oldMetaDescTag; new = $newMetaDescTag },
    @{ name = "OgTitle"; old = $oldOgTitleTag; new = $newOgTitleTag },
    @{ name = "OgDesc"; old = $oldOgDescTag; new = $newOgDescTag },
    @{ name = "TwTitle"; old = $oldTwTitleTag; new = $newTwTitleTag },
    @{ name = "TwDesc"; old = $oldTwDescTag; new = $newTwDescTag },
    @{ name = "MegaTab"; old = $oldMegaTab; new = $newMegaTab },
    @{ name = "MegaPanel"; old = $oldMegaPanel; new = $newMegaPanel },
    @{ name = "MobileAcc"; old = $oldMobileAcc; new = $newMobileAcc },
    @{ name = "Breadcrumb"; old = $oldBreadcrumb; new = $newBreadcrumb },
    @{ name = "Badge"; old = $oldBadge; new = $newBadge },
    @{ name = "Heading"; old = $oldHeading; new = $newHeading }
)

foreach ($t in $targets) {
    if (-not $text.Contains($t.old)) {
        throw ("Target not found in ar/about/index.html: {0}" -f $t.name)
    }
    $text = $text.Replace($t.old, $t.new)
}

# Header #aboutUsDropdown exact slice
$idx = $text.IndexOf('<div class="nav-dropdown-item category-dropdown-item" id="aboutUsDropdown">')
if ($idx -lt 0) {
    throw "aboutUsDropdown not found in ar/about/index.html"
}
$end = $text.IndexOf('</nav>', $idx)
if ($end -lt 0) {
    throw "</nav> after aboutUsDropdown not found in ar/about/index.html"
}

$u_toggleAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0641\u062a\u062d \u0642\u0627\u0626\u0645\u0629 \u0645\u0646 \u0646\u062d\u0646")
$u_contactAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u062a\u0635\u0644 \u0628\u0646\u0627")
$u_disclaimerAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0625\u062e\u0644\u0627\u0621 \u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629")
$u_privacyAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0633\u064a\u0627\u0633\u0629 \u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629")
$u_termsAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0634\u0631\u0648\u0637 \u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645")

$newDropdownSlice = @"
<div class="nav-dropdown-item category-dropdown-item" id="aboutUsDropdown">
            <a href="/ar/about/" class="nav-link-item about-hub-link active" aria-current="page">$u_minNahnu</a>
            <button type="button" class="nav-dropdown-btn about-arrow-btn" aria-expanded="false" aria-haspopup="true" aria-label="$u_toggleAr">
              <i class="fas fa-chevron-down nav-dropdown-arrow"></i>
            </button>
            <div class="category-dropdown-menu" role="menu">
              <a href="/ar/contact/" class="category-dropdown-link" role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">$u_contactAr</span>
              </a>
              <a href="/ar/disclaimer/" class="category-dropdown-link" role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">$u_disclaimerAr</span>
              </a>
              <a href="/ar/privacy-policy/" class="category-dropdown-link" role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">$u_privacyAr</span>
              </a>
              <a href="/ar/terms/" class="category-dropdown-link" role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">$u_termsAr</span>
              </a>
            </div>
          </div>
        
"@

$newDropdownSliceCrLf = $newDropdownSlice.Replace("`r`n", "`n").Replace("`n", "`r`n")
$text = $text.Substring(0, $idx) + $newDropdownSliceCrLf + $text.Substring($end)

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText('ar/about/index.html', $text, $utf8NoBom)
Write-Output "Successfully updated ar/about/index.html cleanly"
