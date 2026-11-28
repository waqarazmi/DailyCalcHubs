# Strict Implementation Script for 16 Breadcrumb Corrections
# Preserves BOM, CRLF, and UTF-8 encoding

$ErrorActionPreference = "Stop"

$utf8WithBom = New-Object System.Text.UTF8Encoding($true)
$utf8NoBom   = New-Object System.Text.UTF8Encoding($false)

function Apply-FixToFile {
    param(
        [string]$FilePath,
        [string]$OldText,
        [string]$NewText,
        [bool]$ExpectedBom
    )

    if (-not (Test-Path $FilePath)) {
        throw "File not found: $FilePath"
    }

    $bytes = [System.IO.File]::ReadAllBytes($FilePath)
    $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
    if ($hasBom -ne $ExpectedBom) {
        throw "BOM mismatch for $FilePath. Expected: $ExpectedBom, Actual: $hasBom"
    }

    $rawContent = [System.IO.File]::ReadAllText($FilePath)
    $content = $rawContent.Replace("`r`n", "`n")
    $searchTarget = $OldText.Replace("`r`n", "`n")
    $replacement = $NewText.Replace("`r`n", "`n")

    if (-not $content.Contains($searchTarget)) {
        throw "Target string not found in $FilePath"
    }

    $firstIdx = $content.IndexOf($searchTarget)
    $lastIdx = $content.LastIndexOf($searchTarget)
    if ($firstIdx -ne $lastIdx) {
        throw "Target string appears multiple times in $FilePath"
    }

    $newContent = $content.Substring(0, $firstIdx) + $replacement + $content.Substring($firstIdx + $searchTarget.Length)

    # Convert to CRLF
    $finalContent = $newContent.Replace("`n", "`r`n")

    $encoding = if ($ExpectedBom) { $utf8WithBom } else { $utf8NoBom }
    [System.IO.File]::WriteAllText($FilePath, $finalContent, $encoding)

    Write-Output "Successfully updated: $FilePath"
}

Write-Output "=== APPLYING 16 BREADCRUMB CORRECTIONS ==="

# -------------------------------------------------------------
# GROUP A: 8 CATEGORY HUBS
# -------------------------------------------------------------

# 1. saudi-iqama-calculator/index.html (BOM: True)
$target1_style = @"
    /* Hero */
    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #f8fafc 100%);
"@
$repl1_style = @"
    /* Breadcrumbs */
    .breadcrumbs-bar { background: #fff; border-bottom: 1px solid var(--border-light); padding: 12px 0; font-size: 13px; }
    .breadcrumbs-bar a { color: var(--text-muted); text-decoration: none; }
    .breadcrumbs-bar a:hover { color: var(--orange-saudi); }
    .breadcrumbs-bar span { color: #94a3b8; margin: 0 8px; }
    .breadcrumbs-bar .current-crumb { color: var(--navy-dark); font-weight: 600; }

    /* Hero */
    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #f8fafc 100%);
"@

$target1_html = @"
        </a>
      </div>
    </div>
  </div>

  <!-- Hero -->
  <section class="hub-hero">
"@
$repl1_html = @"
        </a>
      </div>
    </div>
  </div>

  <!-- Breadcrumbs -->
  <div class="breadcrumbs-bar">
    <div class="container">
      <a href="/">Home</a>
      <span>/</span>
      <span class="current-crumb">Saudi Iqama Calculator</span>
    </div>
  </div>

  <!-- Hero -->
  <section class="hub-hero">
"@

Apply-FixToFile -FilePath "saudi-iqama-calculator/index.html" -OldText $target1_style -NewText $repl1_style -ExpectedBom $true
Apply-FixToFile -FilePath "saudi-iqama-calculator/index.html" -OldText $target1_html -NewText $repl1_html -ExpectedBom $true


# 2. everyday-smart-calculator/index.html (BOM: True)
$target2_style = @"
    /* Hero */
    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #f8fafc 100%);
"@
$repl2_style = @"
    /* Breadcrumbs */
    .breadcrumbs-bar { background: #fff; border-bottom: 1px solid var(--border-light); padding: 12px 0; font-size: 13px; }
    .breadcrumbs-bar a { color: var(--text-muted); text-decoration: none; }
    .breadcrumbs-bar a:hover { color: var(--sky-dark); }
    .breadcrumbs-bar span { color: #94a3b8; margin: 0 8px; }
    .breadcrumbs-bar .current-crumb { color: var(--navy-dark); font-weight: 600; }

    /* Hero */
    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #f8fafc 100%);
"@

$target2_html = @"
      </div>
    </div>
  </div>

  <!-- Hero -->
  <section class="hub-hero">
"@
$repl2_html = @"
      </div>
    </div>
  </div>

  <!-- Breadcrumbs -->
  <div class="breadcrumbs-bar">
    <div class="container">
      <a href="/">Home</a>
      <span>/</span>
      <span class="current-crumb">Everyday Smart Calculator</span>
    </div>
  </div>

  <!-- Hero -->
  <section class="hub-hero">
"@

Apply-FixToFile -FilePath "everyday-smart-calculator/index.html" -OldText $target2_style -NewText $repl2_style -ExpectedBom $true
Apply-FixToFile -FilePath "everyday-smart-calculator/index.html" -OldText $target2_html -NewText $repl2_html -ExpectedBom $true


# 3. shariah-sip-calculator/index.html (BOM: True)
$target3_style = @"
    /* Hero */
    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #fffbeb 100%);
"@
$repl3_style = @"
    /* Breadcrumbs */
    .breadcrumbs-bar { background: #fff; border-bottom: 1px solid var(--border-light); padding: 12px 0; font-size: 13px; }
    .breadcrumbs-bar a { color: var(--text-muted); text-decoration: none; }
    .breadcrumbs-bar a:hover { color: var(--amber-primary); }
    .breadcrumbs-bar span { color: #94a3b8; margin: 0 8px; }
    .breadcrumbs-bar .current-crumb { color: var(--navy-dark); font-weight: 600; }

    /* Hero */
    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #fffbeb 100%);
"@

$target3_html = @"
        </a>
      </div>
    </div>
  </div>

  <!-- Hero Section -->
  <section class="hub-hero">
"@
$repl3_html = @"
        </a>
      </div>
    </div>
  </div>

  <!-- Breadcrumbs -->
  <div class="breadcrumbs-bar">
    <div class="container">
      <a href="/">Home</a>
      <span>/</span>
      <span class="current-crumb">Shariah SIP Calculator</span>
    </div>
  </div>

  <!-- Hero Section -->
  <section class="hub-hero">
"@

Apply-FixToFile -FilePath "shariah-sip-calculator/index.html" -OldText $target3_style -NewText $repl3_style -ExpectedBom $true
Apply-FixToFile -FilePath "shariah-sip-calculator/index.html" -OldText $target3_html -NewText $repl3_html -ExpectedBom $true


# 4. travel-booking-calculator/index.html (BOM: True)
$target4_style = @"
    /* Hero */
    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #fff1f2 100%);
"@
$repl4_style = @"
    /* Breadcrumbs */
    .breadcrumbs-bar { background: #fff; border-bottom: 1px solid var(--border-light); padding: 12px 0; font-size: 13px; }
    .breadcrumbs-bar a { color: var(--text-muted); text-decoration: none; }
    .breadcrumbs-bar a:hover { color: var(--crimson-primary); }
    .breadcrumbs-bar span { color: #94a3b8; margin: 0 8px; }
    .breadcrumbs-bar .current-crumb { color: var(--navy-dark); font-weight: 600; }

    /* Hero */
    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #fff1f2 100%);
"@

$target4_html = @"
        </a>
      </div>
    </div>
  </div>

  <!-- Hero Section -->
  <section class="hub-hero">
"@
$repl4_html = @"
        </a>
      </div>
    </div>
  </div>

  <!-- Breadcrumbs -->
  <div class="breadcrumbs-bar">
    <div class="container">
      <a href="/">Home</a>
      <span>/</span>
      <span class="current-crumb">Travel &amp; Booking Calculator</span>
    </div>
  </div>

  <!-- Hero Section -->
  <section class="hub-hero">
"@

Apply-FixToFile -FilePath "travel-booking-calculator/index.html" -OldText $target4_style -NewText $repl4_style -ExpectedBom $true
Apply-FixToFile -FilePath "travel-booking-calculator/index.html" -OldText $target4_html -NewText $repl4_html -ExpectedBom $true


# 5. ar/saudi-iqama-calculator/index.html (BOM: True)
$target5_html = @"
        </a>
      </div>
    </div>
  </div>

  <!-- Hero Section -->
  <section class="hub-hero">
"@
$repl5_html = @"
        </a>
      </div>
    </div>
  </div>

  <!-- Breadcrumbs -->
  <div class="breadcrumbs-bar">
    <div class="container">
      <a href="/ar/">" + [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629") + @"</a>
      <span>/</span>
      <span class="current-crumb">" + [System.Text.RegularExpressions.Regex]::Unescape("\u062d\u0627\u0633\u0628\u0629\u0020\u0631\u0633\u0648\u0645\u0020\u0627\u0644\u0625\u0642\u0627\u0645\u0629\u0020\u0648\u0627\u0644\u0645\u0631\u0627\u0641\u0642\u064a\u0646") + @"</span>
    </div>
  </div>

  <!-- Hero Section -->
  <section class="hub-hero">
"@

Apply-FixToFile -FilePath "ar/saudi-iqama-calculator/index.html" -OldText $target5_html -NewText $repl5_html -ExpectedBom $true


# 6. ar/everyday-smart-calculator/index.html (BOM: True)
$target6_html = @"
        </a>
      </div>
    </div>
  </div>

  <!-- Hero Section -->
  <section class="hub-hero">
"@
$repl6_html = @"
        </a>
      </div>
    </div>
  </div>

  <!-- Breadcrumbs -->
  <div class="breadcrumbs-bar">
    <div class="container">
      <a href="/ar/">" + [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629") + @"</a>
      <span>/</span>
      <span class="current-crumb">" + [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u062d\u0627\u0633\u0628\u0629\u0020\u0627\u0644\u064a\u0648\u0645\u064a\u0629\u0020\u0627\u0644\u0630\u0643\u064a\u0629") + @"</span>
    </div>
  </div>

  <!-- Hero Section -->
  <section class="hub-hero">
"@

Apply-FixToFile -FilePath "ar/everyday-smart-calculator/index.html" -OldText $target6_html -NewText $repl6_html -ExpectedBom $true


# 7. ar/shariah-sip-calculator/index.html (BOM: True)
$target7_html = @"
        </a>
      </div>
    </div>
  </div>

  <!-- Hero Section -->
  <section class="hub-hero">
"@
$repl7_html = @"
        </a>
      </div>
    </div>
  </div>

  <!-- Breadcrumbs -->
  <div class="breadcrumbs-bar">
    <div class="container">
      <a href="/ar/">" + [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629") + @"</a>
      <span>/</span>
      <span class="current-crumb">" + [System.Text.RegularExpressions.Regex]::Unescape("\u062d\u0627\u0633\u0628\u0629\u0020\u0627\u0644\u0627\u0633\u062a\u062b\u0645\u0627\u0631\u0020\u0648\u0627\u0644\u0627\u062f\u062e\u0627\u0631\u0020\u0627\u0644\u0645\u062a\u0648\u0627\u0641\u0642\u0020\u0645\u0639\u0020\u0627\u0644\u0634\u0631\u064a\u0639\u0629") + @"</span>
    </div>
  </div>

  <!-- Hero Section -->
  <section class="hub-hero">
"@

Apply-FixToFile -FilePath "ar/shariah-sip-calculator/index.html" -OldText $target7_html -NewText $repl7_html -ExpectedBom $true


# 8. ar/travel-booking-calculator/index.html (BOM: True)
$target8_html = @"
        </a>
      </div>
    </div>
  </div>

  <!-- Hero Section -->
  <section class="hub-hero">
"@
$repl8_html = @"
        </a>
      </div>
    </div>
  </div>

  <!-- Breadcrumbs -->
  <div class="breadcrumbs-bar">
    <div class="container">
      <a href="/ar/">" + [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629") + @"</a>
      <span>/</span>
      <span class="current-crumb">" + [System.Text.RegularExpressions.Regex]::Unescape("\u062d\u0627\u0633\u0628\u0629\u0020\u0627\u0644\u0633\u0641\u0631\u0020\u0648\u062d\u062c\u0648\u0632\u0627\u062a\u0020\u0627\u0644\u0637\u064a\u0631\u0627\u0646\u0020\u0648\u0627\u0644\u0641\u0646\u0627\u062f\u0642") + @"</span>
    </div>
  </div>

  <!-- Hero Section -->
  <section class="hub-hero">
"@

Apply-FixToFile -FilePath "ar/travel-booking-calculator/index.html" -OldText $target8_html -NewText $repl8_html -ExpectedBom $true


# -------------------------------------------------------------
# GROUP B: 8 INSTITUTIONAL CHILD PAGES
# -------------------------------------------------------------

# 9. contact/index.html (BOM: True)
$target9 = @"
    <div class="breadcrumbs-wrap">
      <a href="/"><i class="fas fa-home"></i> Home</a>
      <i class="fas fa-chevron-right" style="font-size: 10px;"></i>
      <span>Contact &amp; Support</span>
    </div>
"@
$repl9 = @"
    <div class="breadcrumbs-wrap">
      <a href="/"><i class="fas fa-home"></i> Home</a>
      <i class="fas fa-chevron-right" style="font-size: 10px;"></i>
      <a href="/about/">About Us</a>
      <i class="fas fa-chevron-right" style="font-size: 10px;"></i>
      <span>Contact &amp; Support</span>
    </div>
"@
Apply-FixToFile -FilePath "contact/index.html" -OldText $target9 -NewText $repl9 -ExpectedBom $true


# 10. disclaimer/index.html (BOM: True)
$target10 = @"
    <div class="breadcrumbs-wrap">
      <a href="/"><i class="fas fa-home"></i> Home</a>
      <i class="fas fa-chevron-right" style="font-size: 10px;"></i>
      <span>Legal Disclaimer</span>
    </div>
"@
$repl10 = @"
    <div class="breadcrumbs-wrap">
      <a href="/"><i class="fas fa-home"></i> Home</a>
      <i class="fas fa-chevron-right" style="font-size: 10px;"></i>
      <a href="/about/">About Us</a>
      <i class="fas fa-chevron-right" style="font-size: 10px;"></i>
      <span>Legal Disclaimer</span>
    </div>
"@
Apply-FixToFile -FilePath "disclaimer/index.html" -OldText $target10 -NewText $repl10 -ExpectedBom $true


# 11. privacy-policy/index.html (BOM: False)
$target11 = @"
    <div class="breadcrumbs-wrap">
      <a href="/"><i class="fas fa-home"></i> Home</a>
      <i class="fas fa-chevron-right" style="font-size: 10px;"></i>
      <span>Privacy Policy</span>
    </div>
"@
$repl11 = @"
    <div class="breadcrumbs-wrap">
      <a href="/"><i class="fas fa-home"></i> Home</a>
      <i class="fas fa-chevron-right" style="font-size: 10px;"></i>
      <a href="/about/">About Us</a>
      <i class="fas fa-chevron-right" style="font-size: 10px;"></i>
      <span>Privacy Policy</span>
    </div>
"@
Apply-FixToFile -FilePath "privacy-policy/index.html" -OldText $target11 -NewText $repl11 -ExpectedBom $false


# 12. terms/index.html (BOM: True)
$target12 = @"
    <div class="breadcrumbs-wrap">
      <a href="/"><i class="fas fa-home"></i> Home</a>
      <i class="fas fa-chevron-right" style="font-size: 10px;"></i>
      <span>Terms of Service</span>
    </div>
"@
$repl12 = @"
    <div class="breadcrumbs-wrap">
      <a href="/"><i class="fas fa-home"></i> Home</a>
      <i class="fas fa-chevron-right" style="font-size: 10px;"></i>
      <a href="/about/">About Us</a>
      <i class="fas fa-chevron-right" style="font-size: 10px;"></i>
      <span>Terms of Service</span>
    </div>
"@
Apply-FixToFile -FilePath "terms/index.html" -OldText $target12 -NewText $repl12 -ExpectedBom $true


# 13. ar/contact/index.html (BOM: True)
$target13 = @"
    <div class="breadcrumbs-wrap">
      <a href="/ar/"><i class="fas fa-home"></i> " + [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629") + @"</a>
      <i class="fas fa-chevron-left" style="font-size: 10px;"></i>
      <span>" + [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u062a\u0635\u0644\u0020\u0628\u0646\u0627\u0020\u0648\u0627\u0644\u062f\u0639\u0645\u0020\u0627\u0644\u0641\u0646\u064a") + @"</span>
    </div>
"@
$repl13 = @"
    <div class="breadcrumbs-wrap">
      <a href="/ar/"><i class="fas fa-home"></i> " + [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629") + @"</a>
      <i class="fas fa-chevron-left" style="font-size: 10px;"></i>
      <a href="/ar/about/">" + [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646\u0020\u0646\u062d\u0646") + @"</a>
      <i class="fas fa-chevron-left" style="font-size: 10px;"></i>
      <span>" + [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u062a\u0635\u0644\u0020\u0628\u0646\u0627\u0020\u0648\u0627\u0644\u062f\u0639\u0645\u0020\u0627\u0644\u0641\u0646\u064a") + @"</span>
    </div>
"@
Apply-FixToFile -FilePath "ar/contact/index.html" -OldText $target13 -NewText $repl13 -ExpectedBom $true


# 14. ar/disclaimer/index.html (BOM: True)
$target14 = @"
    <div class="breadcrumbs-wrap">
      <a href="/ar/"><i class="fas fa-home"></i> " + [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629") + @"</a>
      <i class="fas fa-chevron-left" style="font-size: 10px;"></i>
      <span>" + [System.Text.RegularExpressions.Regex]::Unescape("\u0625\u062e\u0644\u0627\u0621\u0020\u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629\u0020\u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629") + @"</span>
    </div>
"@
$repl14 = @"
    <div class="breadcrumbs-wrap">
      <a href="/ar/"><i class="fas fa-home"></i> " + [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629") + @"</a>
      <i class="fas fa-chevron-left" style="font-size: 10px;"></i>
      <a href="/ar/about/">" + [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646\u0020\u0646\u062d\u0646") + @"</a>
      <i class="fas fa-chevron-left" style="font-size: 10px;"></i>
      <span>" + [System.Text.RegularExpressions.Regex]::Unescape("\u0625\u062e\u0644\u0627\u0621\u0020\u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629\u0020\u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629") + @"</span>
    </div>
"@
Apply-FixToFile -FilePath "ar/disclaimer/index.html" -OldText $target14 -NewText $repl14 -ExpectedBom $true


# 15. ar/privacy-policy/index.html (BOM: False)
$target15 = @"
    <div class="breadcrumbs-wrap">
      <a href="/ar/"><i class="fas fa-home"></i> " + [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629") + @"</a>
      <i class="fas fa-chevron-left" style="font-size: 10px;"></i>
      <span>" + [System.Text.RegularExpressions.Regex]::Unescape("\u0633\u064a\u0627\u0633\u0629\u0020\u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629") + @"</span>
    </div>
"@
$repl15 = @"
    <div class="breadcrumbs-wrap">
      <a href="/ar/"><i class="fas fa-home"></i> " + [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629") + @"</a>
      <i class="fas fa-chevron-left" style="font-size: 10px;"></i>
      <a href="/ar/about/">" + [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646\u0020\u0646\u062d\u0646") + @"</a>
      <i class="fas fa-chevron-left" style="font-size: 10px;"></i>
      <span>" + [System.Text.RegularExpressions.Regex]::Unescape("\u0633\u064a\u0627\u0633\u0629\u0020\u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629") + @"</span>
    </div>
"@
Apply-FixToFile -FilePath "ar/privacy-policy/index.html" -OldText $target15 -NewText $repl15 -ExpectedBom $false


# 16. ar/terms/index.html (BOM: True)
$target16 = @"
    <div class="breadcrumbs-wrap">
      <a href="/ar/"><i class="fas fa-home"></i> " + [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629") + @"</a>
      <i class="fas fa-chevron-left" style="font-size: 10px;"></i>
      <span>" + [System.Text.RegularExpressions.Regex]::Unescape("\u0634\u0631\u0648\u0637\u0020\u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645") + @"</span>
    </div>
"@
$repl16 = @"
    <div class="breadcrumbs-wrap">
      <a href="/ar/"><i class="fas fa-home"></i> " + [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629") + @"</a>
      <i class="fas fa-chevron-left" style="font-size: 10px;"></i>
      <a href="/ar/about/">" + [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646\u0020\u0646\u062d\u0646") + @"</a>
      <i class="fas fa-chevron-left" style="font-size: 10px;"></i>
      <span>" + [System.Text.RegularExpressions.Regex]::Unescape("\u0634\u0631\u0648\u0637\u0020\u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645") + @"</span>
    </div>
"@
Apply-FixToFile -FilePath "ar/terms/index.html" -OldText $target16 -NewText $repl16 -ExpectedBom $true

Write-Output "ALL 16 FILES SUCCESSFULLY UPDATED!"
