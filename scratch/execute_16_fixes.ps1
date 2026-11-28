# Clean, Line-Ending Preserving Execution Script for 16 Breadcrumb Fixes
$ErrorActionPreference = "Stop"

$utf8WithBom = New-Object System.Text.UTF8Encoding($true)
$utf8NoBom   = New-Object System.Text.UTF8Encoding($false)

# First reset working tree to ensure clean starting state
& git checkout -- .

$arHome = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629")
$arAbout = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646\u0020\u0646\u062d\u0646")
$arIqamaCat = [System.Text.RegularExpressions.Regex]::Unescape("\u062d\u0627\u0633\u0628\u0629\u0020\u0631\u0633\u0648\u0645\u0020\u0627\u0644\u0625\u0642\u0627\u0645\u0629\u0020\u0648\u0627\u0644\u0645\u0631\u0627\u0641\u0642\u064a\u0646")
$arEverydayCat = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u062d\u0627\u0633\u0628\u0629\u0020\u0627\u0644\u064a\u0648\u0645\u064a\u0629\u0020\u0627\u0644\u0630\u0643\u064a\u0629")
$arSipCat = [System.Text.RegularExpressions.Regex]::Unescape("\u062d\u0627\u0633\u0628\u0629\u0020\u0627\u0644\u0627\u0633\u062a\u062b\u0645\u0627\u0631\u0020\u0648\u0627\u0644\u0627\u062f\u062e\u0627\u0631\u0020\u0627\u0644\u0645\u062a\u0648\u0627\u0641\u0642\u0020\u0645\u0639\u0020\u0627\u0644\u0634\u0631\u064a\u0639\u0629")
$arTravelCat = [System.Text.RegularExpressions.Regex]::Unescape("\u062d\u0627\u0633\u0628\u0629\u0020\u0627\u0644\u0633\u0641\u0631\u0020\u0648\u062d\u062c\u0648\u0632\u0627\u062a\u0020\u0627\u0644\u0637\u064a\u0631\u0627\u0646\u0020\u0648\u0627\u0644\u0641\u0646\u0627\u062f\u0642")

$arContact = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u062a\u0635\u0644\u0020\u0628\u0646\u0627\u0020\u0648\u0627\u0644\u062f\u0639\u0645\u0020\u0627\u0644\u0641\u0646\u064a")
$arDisclaimer = [System.Text.RegularExpressions.Regex]::Unescape("\u0625\u062e\u0644\u0627\u0621\u0020\u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629\u0020\u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629")
$arPrivacy = [System.Text.RegularExpressions.Regex]::Unescape("\u0633\u064a\u0627\u0633\u0629\u0020\u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629")
$arTerms = [System.Text.RegularExpressions.Regex]::Unescape("\u0634\u0631\u0648\u0637\u0020\u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645")

function Apply-Replacement {
    param(
        [string]$FilePath,
        [string]$Target,
        [string]$Replacement,
        [bool]$HasBom
    )
    $content = [System.IO.File]::ReadAllText($FilePath)
    if (-not $content.Contains($Target)) {
        throw "Target not found in $FilePath"
    }
    $firstIdx = $content.IndexOf($Target)
    $lastIdx = $content.LastIndexOf($Target)
    if ($firstIdx -ne $lastIdx) {
        throw "Target appears multiple times in $FilePath"
    }
    $content = $content.Substring(0, $firstIdx) + $Replacement + $content.Substring($firstIdx + $Target.Length)
    $enc = if ($HasBom) { $utf8WithBom } else { $utf8NoBom }
    [System.IO.File]::WriteAllText($FilePath, $content, $enc)
    Write-Output "Applied to $FilePath"
}

# 1. saudi-iqama-calculator/index.html (BOM: True)
$t1_s = "    /* Hero */`r`n    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #f8fafc 100%);"
$r1_s = "    /* Breadcrumbs */`r`n    .breadcrumbs-bar { background: #fff; border-bottom: 1px solid var(--border-light); padding: 12px 0; font-size: 13px; }`r`n    .breadcrumbs-bar a { color: var(--text-muted); text-decoration: none; }`r`n    .breadcrumbs-bar a:hover { color: var(--orange-saudi); }`r`n    .breadcrumbs-bar span { color: #94a3b8; margin: 0 8px; }`r`n    .breadcrumbs-bar .current-crumb { color: var(--navy-dark); font-weight: 600; }`r`n`r`n    /* Hero */`r`n    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #f8fafc 100%);"
$t1_h = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero -->`r`n  <section class=""hub-hero"">"
$r1_h = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Breadcrumbs -->`r`n  <div class=""breadcrumbs-bar"">`r`n    <div class=""container"">`r`n      <a href=""/"">Home</a>`r`n      <span>/</span>`r`n      <span class=""current-crumb"">Saudi Iqama Calculator</span>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero -->`r`n  <section class=""hub-hero"">"
Apply-Replacement -FilePath "saudi-iqama-calculator/index.html" -Target $t1_s -Replacement $r1_s -HasBom $true
Apply-Replacement -FilePath "saudi-iqama-calculator/index.html" -Target $t1_h -Replacement $r1_h -HasBom $true

# 2. everyday-smart-calculator/index.html (BOM: True)
$t2_s = "    /* Hero */`r`n    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #f8fafc 100%);"
$r2_s = "    /* Breadcrumbs */`r`n    .breadcrumbs-bar { background: #fff; border-bottom: 1px solid var(--border-light); padding: 12px 0; font-size: 13px; }`r`n    .breadcrumbs-bar a { color: var(--text-muted); text-decoration: none; }`r`n    .breadcrumbs-bar a:hover { color: var(--sky-dark); }`r`n    .breadcrumbs-bar span { color: #94a3b8; margin: 0 8px; }`r`n    .breadcrumbs-bar .current-crumb { color: var(--navy-dark); font-weight: 600; }`r`n`r`n    /* Hero */`r`n    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #f8fafc 100%);"
$t2_h = "      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero -->`r`n  <section class=""hub-hero"">"
$r2_h = "      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Breadcrumbs -->`r`n  <div class=""breadcrumbs-bar"">`r`n    <div class=""container"">`r`n      <a href=""/"">Home</a>`r`n      <span>/</span>`r`n      <span class=""current-crumb"">Everyday Smart Calculator</span>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero -->`r`n  <section class=""hub-hero"">"
Apply-Replacement -FilePath "everyday-smart-calculator/index.html" -Target $t2_s -Replacement $r2_s -HasBom $true
Apply-Replacement -FilePath "everyday-smart-calculator/index.html" -Target $t2_h -Replacement $r2_h -HasBom $true

# 3. shariah-sip-calculator/index.html (BOM: True)
$t3_s = "    /* Hero */`r`n    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #fffbeb 100%);"
$r3_s = "    /* Breadcrumbs */`r`n    .breadcrumbs-bar { background: #fff; border-bottom: 1px solid var(--border-light); padding: 12px 0; font-size: 13px; }`r`n    .breadcrumbs-bar a { color: var(--text-muted); text-decoration: none; }`r`n    .breadcrumbs-bar a:hover { color: var(--amber-primary); }`r`n    .breadcrumbs-bar span { color: #94a3b8; margin: 0 8px; }`r`n    .breadcrumbs-bar .current-crumb { color: var(--navy-dark); font-weight: 600; }`r`n`r`n    /* Hero */`r`n    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #fffbeb 100%);"
$t3_h = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero Section -->`r`n  <section class=""hub-hero"">"
$r3_h = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Breadcrumbs -->`r`n  <div class=""breadcrumbs-bar"">`r`n    <div class=""container"">`r`n      <a href=""/"">Home</a>`r`n      <span>/</span>`r`n      <span class=""current-crumb"">Shariah SIP Calculator</span>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero Section -->`r`n  <section class=""hub-hero"">"
Apply-Replacement -FilePath "shariah-sip-calculator/index.html" -Target $t3_s -Replacement $r3_s -HasBom $true
Apply-Replacement -FilePath "shariah-sip-calculator/index.html" -Target $t3_h -Replacement $r3_h -HasBom $true

# 4. travel-booking-calculator/index.html (BOM: True)
$t4_s = "    /* Hero */`r`n    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #fff1f2 100%);"
$r4_s = "    /* Breadcrumbs */`r`n    .breadcrumbs-bar { background: #fff; border-bottom: 1px solid var(--border-light); padding: 12px 0; font-size: 13px; }`r`n    .breadcrumbs-bar a { color: var(--text-muted); text-decoration: none; }`r`n    .breadcrumbs-bar a:hover { color: var(--crimson-primary); }`r`n    .breadcrumbs-bar span { color: #94a3b8; margin: 0 8px; }`r`n    .breadcrumbs-bar .current-crumb { color: var(--navy-dark); font-weight: 600; }`r`n`r`n    /* Hero */`r`n    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #fff1f2 100%);"
$t4_h = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero Section -->`r`n  <section class=""hub-hero"">"
$r4_h = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Breadcrumbs -->`r`n  <div class=""breadcrumbs-bar"">`r`n    <div class=""container"">`r`n      <a href=""/"">Home</a>`r`n      <span>/</span>`r`n      <span class=""current-crumb"">Travel &amp; Booking Calculator</span>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero Section -->`r`n  <section class=""hub-hero"">"
Apply-Replacement -FilePath "travel-booking-calculator/index.html" -Target $t4_s -Replacement $r4_s -HasBom $true
Apply-Replacement -FilePath "travel-booking-calculator/index.html" -Target $t4_h -Replacement $r4_h -HasBom $true

# 5. ar/saudi-iqama-calculator/index.html (BOM: True)
$t5_h = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero Section -->`r`n  <section class=""hub-hero"">"
$r5_h = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Breadcrumbs -->`r`n  <div class=""breadcrumbs-bar"">`r`n    <div class=""container"">`r`n      <a href=""/ar/"">" + $arHome + "</a>`r`n      <span>/</span>`r`n      <span class=""current-crumb"">" + $arIqamaCat + "</span>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero Section -->`r`n  <section class=""hub-hero"">"
Apply-Replacement -FilePath "ar/saudi-iqama-calculator/index.html" -Target $t5_h -Replacement $r5_h -HasBom $true

# 6. ar/everyday-smart-calculator/index.html (BOM: True)
$t6_h = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero Section -->`r`n  <section class=""hub-hero"">"
$r6_h = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Breadcrumbs -->`r`n  <div class=""breadcrumbs-bar"">`r`n    <div class=""container"">`r`n      <a href=""/ar/"">" + $arHome + "</a>`r`n      <span>/</span>`r`n      <span class=""current-crumb"">" + $arEverydayCat + "</span>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero Section -->`r`n  <section class=""hub-hero"">"
Apply-Replacement -FilePath "ar/everyday-smart-calculator/index.html" -Target $t6_h -Replacement $r6_h -HasBom $true

# 7. ar/shariah-sip-calculator/index.html (BOM: True)
$t7_h = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero Section -->`r`n  <section class=""hub-hero"">"
$r7_h = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Breadcrumbs -->`r`n  <div class=""breadcrumbs-bar"">`r`n    <div class=""container"">`r`n      <a href=""/ar/"">" + $arHome + "</a>`r`n      <span>/</span>`r`n      <span class=""current-crumb"">" + $arSipCat + "</span>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero Section -->`r`n  <section class=""hub-hero"">"
Apply-Replacement -FilePath "ar/shariah-sip-calculator/index.html" -Target $t7_h -Replacement $r7_h -HasBom $true

# 8. ar/travel-booking-calculator/index.html (BOM: True)
$t8_h = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero Section -->`r`n  <section class=""hub-hero"">"
$r8_h = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Breadcrumbs -->`r`n  <div class=""breadcrumbs-bar"">`r`n    <div class=""container"">`r`n      <a href=""/ar/"">" + $arHome + "</a>`r`n      <span>/</span>`r`n      <span class=""current-crumb"">" + $arTravelCat + "</span>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero Section -->`r`n  <section class=""hub-hero"">"
Apply-Replacement -FilePath "ar/travel-booking-calculator/index.html" -Target $t8_h -Replacement $r8_h -HasBom $true

# 9. contact/index.html (BOM: True)
$t9 = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/""><i class=""fas fa-home""></i> Home</a>`r`n      <i class=""fas fa-chevron-right"" style=""font-size: 10px;""></i>`r`n      <span>Contact &amp; Support</span>`r`n    </div>"
$r9 = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/""><i class=""fas fa-home""></i> Home</a>`r`n      <i class=""fas fa-chevron-right"" style=""font-size: 10px;""></i>`r`n      <a href=""/about/"">About Us</a>`r`n      <i class=""fas fa-chevron-right"" style=""font-size: 10px;""></i>`r`n      <span>Contact &amp; Support</span>`r`n    </div>"
Apply-Replacement -FilePath "contact/index.html" -Target $t9 -Replacement $r9 -HasBom $true

# 10. disclaimer/index.html (BOM: True)
$t10 = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/""><i class=""fas fa-home""></i> Home</a>`r`n      <i class=""fas fa-chevron-right"" style=""font-size: 10px;""></i>`r`n      <span>Legal Disclaimer</span>`r`n    </div>"
$r10 = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/""><i class=""fas fa-home""></i> Home</a>`r`n      <i class=""fas fa-chevron-right"" style=""font-size: 10px;""></i>`r`n      <a href=""/about/"">About Us</a>`r`n      <i class=""fas fa-chevron-right"" style=""font-size: 10px;""></i>`r`n      <span>Legal Disclaimer</span>`r`n    </div>"
Apply-Replacement -FilePath "disclaimer/index.html" -Target $t10 -Replacement $r10 -HasBom $true

# 11. privacy-policy/index.html (BOM: False)
$t11 = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/""><i class=""fas fa-home""></i> Home</a>`r`n      <i class=""fas fa-chevron-right"" style=""font-size: 10px;""></i>`r`n      <span>Privacy Policy</span>`r`n    </div>"
$r11 = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/""><i class=""fas fa-home""></i> Home</a>`r`n      <i class=""fas fa-chevron-right"" style=""font-size: 10px;""></i>`r`n      <a href=""/about/"">About Us</a>`r`n      <i class=""fas fa-chevron-right"" style=""font-size: 10px;""></i>`r`n      <span>Privacy Policy</span>`r`n    </div>"
Apply-Replacement -FilePath "privacy-policy/index.html" -Target $t11 -Replacement $r11 -HasBom $false

# 12. terms/index.html (BOM: True)
$t12 = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/""><i class=""fas fa-home""></i> Home</a>`r`n      <i class=""fas fa-chevron-right"" style=""font-size: 10px;""></i>`r`n      <span>Terms of Service</span>`r`n    </div>"
$r12 = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/""><i class=""fas fa-home""></i> Home</a>`r`n      <i class=""fas fa-chevron-right"" style=""font-size: 10px;""></i>`r`n      <a href=""/about/"">About Us</a>`r`n      <i class=""fas fa-chevron-right"" style=""font-size: 10px;""></i>`r`n      <span>Terms of Service</span>`r`n    </div>"
Apply-Replacement -FilePath "terms/index.html" -Target $t12 -Replacement $r12 -HasBom $true

# 13. ar/contact/index.html (BOM: True)
$t13 = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/ar/""><i class=""fas fa-home""></i> " + $arHome + "</a>`r`n      <i class=""fas fa-chevron-left"" style=""font-size: 10px;""></i>`r`n      <span>" + $arContact + "</span>`r`n    </div>"
$r13 = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/ar/""><i class=""fas fa-home""></i> " + $arHome + "</a>`r`n      <i class=""fas fa-chevron-left"" style=""font-size: 10px;""></i>`r`n      <a href=""/ar/about/"">" + $arAbout + "</a>`r`n      <i class=""fas fa-chevron-left"" style=""font-size: 10px;""></i>`r`n      <span>" + $arContact + "</span>`r`n    </div>"
Apply-Replacement -FilePath "ar/contact/index.html" -Target $t13 -Replacement $r13 -HasBom $true

# 14. ar/disclaimer/index.html (BOM: True)
$t14 = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/ar/""><i class=""fas fa-home""></i> " + $arHome + "</a>`r`n      <i class=""fas fa-chevron-left"" style=""font-size: 10px;""></i>`r`n      <span>" + $arDisclaimer + "</span>`r`n    </div>"
$r14 = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/ar/""><i class=""fas fa-home""></i> " + $arHome + "</a>`r`n      <i class=""fas fa-chevron-left"" style=""font-size: 10px;""></i>`r`n      <a href=""/ar/about/"">" + $arAbout + "</a>`r`n      <i class=""fas fa-chevron-left"" style=""font-size: 10px;""></i>`r`n      <span>" + $arDisclaimer + "</span>`r`n    </div>"
Apply-Replacement -FilePath "ar/disclaimer/index.html" -Target $t14 -Replacement $r14 -HasBom $true

# 15. ar/privacy-policy/index.html (BOM: False)
$t15 = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/ar/""><i class=""fas fa-home""></i> " + $arHome + "</a>`r`n      <i class=""fas fa-chevron-left"" style=""font-size: 10px;""></i>`r`n      <span>" + $arPrivacy + "</span>`r`n    </div>"
$r15 = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/ar/""><i class=""fas fa-home""></i> " + $arHome + "</a>`r`n      <i class=""fas fa-chevron-left"" style=""font-size: 10px;""></i>`r`n      <a href=""/ar/about/"">" + $arAbout + "</a>`r`n      <i class=""fas fa-chevron-left"" style=""font-size: 10px;""></i>`r`n      <span>" + $arPrivacy + "</span>`r`n    </div>"
Apply-Replacement -FilePath "ar/privacy-policy/index.html" -Target $t15 -Replacement $r15 -HasBom $false

# 16. ar/terms/index.html (BOM: True)
$t16 = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/ar/""><i class=""fas fa-home""></i> " + $arHome + "</a>`r`n      <i class=""fas fa-chevron-left"" style=""font-size: 10px;""></i>`r`n      <span>" + $arTerms + "</span>`r`n    </div>"
$r16 = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/ar/""><i class=""fas fa-home""></i> " + $arHome + "</a>`r`n      <i class=""fas fa-chevron-left"" style=""font-size: 10px;""></i>`r`n      <a href=""/ar/about/"">" + $arAbout + "</a>`r`n      <i class=""fas fa-chevron-left"" style=""font-size: 10px;""></i>`r`n      <span>" + $arTerms + "</span>`r`n    </div>"
Apply-Replacement -FilePath "ar/terms/index.html" -Target $t16 -Replacement $r16 -HasBom $true

Write-Output "`n=== ALL 16 FILES SUCCESSFULLY APPLIED ==="
