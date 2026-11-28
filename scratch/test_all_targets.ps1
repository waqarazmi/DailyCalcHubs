$arHome = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629")
$arAbout = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646\u0020\u0646\u062d\u0646")
$arContact = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u062a\u0635\u0644\u0020\u0628\u0646\u0627\u0020\u0648\u0627\u0644\u062f\u0639\u0645\u0020\u0627\u0644\u0641\u0646\u064a")
$arDisclaimer = [System.Text.RegularExpressions.Regex]::Unescape("\u0625\u062e\u0644\u0627\u0621\u0020\u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629\u0020\u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629")
$arPrivacy = [System.Text.RegularExpressions.Regex]::Unescape("\u0633\u064a\u0627\u0633\u0629\u0020\u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629")
$arTerms = [System.Text.RegularExpressions.Regex]::Unescape("\u0634\u0631\u0648\u0637\u0020\u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645")

$tests = @(
    @{
        File = "everyday-smart-calculator/index.html"
        StyleTarget = "    /* Hero */`r`n    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #f8fafc 100%);"
        HtmlTarget = "      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero -->`r`n  <section class=""hub-hero"">"
    },
    @{
        File = "shariah-sip-calculator/index.html"
        StyleTarget = "    /* Hero */`r`n    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #fffbeb 100%);"
        HtmlTarget = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero Section -->`r`n  <section class=""hub-hero"">"
    },
    @{
        File = "travel-booking-calculator/index.html"
        StyleTarget = "    /* Hero */`r`n    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #fff1f2 100%);"
        HtmlTarget = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero Section -->`r`n  <section class=""hub-hero"">"
    },
    @{
        File = "ar/saudi-iqama-calculator/index.html"
        HtmlTarget = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero Section -->`r`n  <section class=""hub-hero"">"
    },
    @{
        File = "ar/everyday-smart-calculator/index.html"
        HtmlTarget = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero Section -->`r`n  <section class=""hub-hero"">"
    },
    @{
        File = "ar/shariah-sip-calculator/index.html"
        HtmlTarget = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero Section -->`r`n  <section class=""hub-hero"">"
    },
    @{
        File = "ar/travel-booking-calculator/index.html"
        HtmlTarget = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero Section -->`r`n  <section class=""hub-hero"">"
    },
    @{
        File = "contact/index.html"
        HtmlTarget = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/""><i class=""fas fa-home""></i> Home</a>`r`n      <i class=""fas fa-chevron-right"" style=""font-size: 10px;""></i>`r`n      <span>Contact &amp; Support</span>`r`n    </div>"
    },
    @{
        File = "disclaimer/index.html"
        HtmlTarget = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/""><i class=""fas fa-home""></i> Home</a>`r`n      <i class=""fas fa-chevron-right"" style=""font-size: 10px;""></i>`r`n      <span>Legal Disclaimer</span>`r`n    </div>"
    },
    @{
        File = "privacy-policy/index.html"
        HtmlTarget = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/""><i class=""fas fa-home""></i> Home</a>`r`n      <i class=""fas fa-chevron-right"" style=""font-size: 10px;""></i>`r`n      <span>Privacy Policy</span>`r`n    </div>"
    },
    @{
        File = "terms/index.html"
        HtmlTarget = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/""><i class=""fas fa-home""></i> Home</a>`r`n      <i class=""fas fa-chevron-right"" style=""font-size: 10px;""></i>`r`n      <span>Terms of Service</span>`r`n    </div>"
    },
    @{
        File = "ar/contact/index.html"
        HtmlTarget = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/ar/""><i class=""fas fa-home""></i> " + $arHome + "</a>`r`n      <i class=""fas fa-chevron-left"" style=""font-size: 10px;""></i>`r`n      <span>" + $arContact + "</span>`r`n    </div>"
    },
    @{
        File = "ar/disclaimer/index.html"
        HtmlTarget = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/ar/""><i class=""fas fa-home""></i> " + $arHome + "</a>`r`n      <i class=""fas fa-chevron-left"" style=""font-size: 10px;""></i>`r`n      <span>" + $arDisclaimer + "</span>`r`n    </div>"
    },
    @{
        File = "ar/privacy-policy/index.html"
        HtmlTarget = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/ar/""><i class=""fas fa-home""></i> " + $arHome + "</a>`r`n      <i class=""fas fa-chevron-left"" style=""font-size: 10px;""></i>`r`n      <span>" + $arPrivacy + "</span>`r`n    </div>"
    },
    @{
        File = "ar/terms/index.html"
        HtmlTarget = "    <div class=""breadcrumbs-wrap"">`r`n      <a href=""/ar/""><i class=""fas fa-home""></i> " + $arHome + "</a>`r`n      <i class=""fas fa-chevron-left"" style=""font-size: 10px;""></i>`r`n      <span>" + $arTerms + "</span>`r`n    </div>"
    }
)

$results = foreach ($t in $tests) {
    $f = $t.File
    $raw = [System.IO.File]::ReadAllText($f)
    $hasStyle = if ($t.StyleTarget) { $raw.Contains($t.StyleTarget) } else { "N/A" }
    $hasHtml = $raw.Contains($t.HtmlTarget)
    [PSCustomObject]@{
        File = $f
        StyleMatch = $hasStyle
        HtmlMatch = $hasHtml
    }
}
$results | Format-Table -AutoSize
