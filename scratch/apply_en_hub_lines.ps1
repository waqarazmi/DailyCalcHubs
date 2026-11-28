$ErrorActionPreference = "Stop"

$lines = [System.IO.File]::ReadAllLines('about/index.html')

$emDash = [System.Text.RegularExpressions.Regex]::Unescape("\u2014")

# 1. Meta and Title
for ($i = 0; $i -lt 50; $i++) {
    if ($lines[$i] -match '<title>') {
        $lines[$i] = ('  <title>About DailyCalcHubs {0} Precision Everyday Financial &amp; Utility Calculators</title>' -f $emDash)
    }
    if ($lines[$i] -match '<meta name="description"') {
        $lines[$i] = '  <meta name="description" content="Learn about DailyCalcHubs, our mission to simplify everyday finance, remittance, salary, Iqama, and travel calculations for Gulf expatriates and global households.">'
    }
    if ($lines[$i] -match '<meta property="og:title"') {
        $lines[$i] = ('  <meta property="og:title" content="About DailyCalcHubs {0} Precision Everyday Financial &amp; Utility Calculators">' -f $emDash)
    }
    if ($lines[$i] -match '<meta property="og:description"') {
        $lines[$i] = '  <meta property="og:description" content="Learn about DailyCalcHubs, our mission to provide transparent, high-precision everyday financial, administrative, and travel calculation engines.">'
    }
    if ($lines[$i] -match '<meta name="twitter:title"') {
        $lines[$i] = ('  <meta name="twitter:title" content="About DailyCalcHubs {0} Precision Everyday Financial &amp; Utility Calculators">' -f $emDash)
    }
    if ($lines[$i] -match '<meta name="twitter:description"') {
        $lines[$i] = '  <meta name="twitter:description" content="Learn about DailyCalcHubs, our mission to provide transparent, high-precision everyday financial, administrative, and travel calculation engines.">'
    }
}

# 2. Mega Menu Tab around line 350
for ($i = 345; $i -lt 365; $i++) {
    if ($lines[$i] -match 'id="tab-about"') {
        $lines[$i+4] = '            <span class="mega-cat-tab-title">About Us</span>'
        $lines[$i+5] = '            <span class="mega-cat-tab-count">4</span>'
    }
}

# 3. Mega Menu Panel around line 490
for ($i = 485; $i -lt 510; $i++) {
    if ($lines[$i] -match 'id="panel-about"') {
        $lines[$i+7] = '                  <div class="mega-panel-title">About Us</div>'
        $lines[$i+12] = '                <span>About Us</span>'
    }
}

# 4. Header #aboutUsDropdown around line 520-555
$dropdownStart = -1
$dropdownEnd = -1
for ($i = 515; $i -lt 560; $i++) {
    if ($lines[$i] -match 'id="aboutUsDropdown"') {
        $dropdownStart = $i
    }
    if ($dropdownStart -ge 0 -and $lines[$i] -match '^\s*</div>\s*$' -and $i -gt $dropdownStart + 10) {
        $dropdownEnd = $i
        break
    }
}

if ($dropdownStart -lt 0 -or $dropdownEnd -lt 0) {
    throw "aboutUsDropdown not found"
}

$newDropdownLines = @(
'          <div class="nav-dropdown-item category-dropdown-item" id="aboutUsDropdown">',
'            <a href="/about/" class="nav-link-item about-hub-link active" aria-current="page">About Us</a>',
'            <button type="button" class="nav-dropdown-btn about-arrow-btn" aria-expanded="false" aria-haspopup="true" aria-label="Toggle About Us menu">',
'              <i class="fas fa-chevron-down nav-dropdown-arrow"></i>',
'            </button>',
'            <div class="category-dropdown-menu" role="menu">',
'              <a href="/contact/" class="category-dropdown-link" role="menuitem">',
'                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Contact &amp; Support</span>',
'              </a>',
'              <a href="/disclaimer/" class="category-dropdown-link" role="menuitem">',
'                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Disclaimer</span>',
'              </a>',
'              <a href="/privacy-policy/" class="category-dropdown-link" role="menuitem">',
'                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Privacy Policy</span>',
'              </a>',
'              <a href="/terms/" class="category-dropdown-link" role="menuitem">',
'                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Terms of Service</span>',
'              </a>',
'            </div>',
'          </div>'
)

# 5. Breadcrumb and Hero Badge around line 730-755
for ($i = 725; $i -lt 760; $i++) {
    if ($lines[$i] -match 'Company Hub \(About Us\)') {
        $lines[$i] = '      <span>About Us</span>'
    }
    if ($lines[$i] -match 'Company Hub &amp; Institutional Governance') {
        $lines[$i] = '      <div class="badge-pill"><i class="fas fa-circle-info"></i> Transparent Everyday Computation</div>'
    }
}

# Reassemble lines
$before = $lines[0..($dropdownStart - 1)]
$after = $lines[($dropdownEnd + 1)..($lines.Length - 1)]
$all = $before + $newDropdownLines + $after

$finalContent = [string]::Join("`r`n", $all)
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText('about/index.html', $finalContent, $utf8NoBom)
Write-Output "Successfully updated about/index.html via line-by-line script"
