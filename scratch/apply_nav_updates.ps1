$ErrorActionPreference = "Stop"

$u_alManassa = [System.Text.RegularExpressions.Regex]::Unescape("\u0639\u0646 \u0627\u0644\u0645\u0646\u0635\u0629")
$u_hubAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0639\u0646 \u062f\u064a\u0644\u064a \u0643\u0627\u0644\u0643 \u0647\u0628\u0632")
$u_contactAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u062a\u0635\u0644 \u0628\u0646\u0627 \u0648\u0627\u0644\u062f\u0639\u0645")
$u_disclaimerAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0625\u062e\u0644\u0627\u0621 \u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629")
$u_privacyAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0633\u064a\u0627\u0633\u0629 \u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629")
$u_termsAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0634\u0631\u0648\u0637 \u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645")
$u_descAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0639\u0644\u0648\u0645\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0648\u0627\u0644\u0633\u064a\u0627\u0633\u0627\u062a \u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629")

# 1. Update navigation-data.json
$navPath = "navigation-data.json"
$navText = [System.IO.File]::ReadAllText($navPath, [System.Text.Encoding]::UTF8)

# Find start of about category
$aboutMarker = '"key":  "about",'
$idx = $navText.IndexOf($aboutMarker)
if ($idx -lt 0) {
    throw "Could not find $aboutMarker in $navPath"
}

# The block starts with "                        {" before "key": "about"
$blockStart = $navText.LastIndexOf("                        {", $idx)
# And ends with "                        }`r`n                    ]`r`n}" or "                        }\n                    ]\n}"
$blockEnd = $navText.IndexOf("                    ]", $idx)
if ($blockStart -lt 0 -or $blockEnd -lt 0) {
    throw "Could not locate block bounds in $navPath"
}

# Find the closing brace of the about object right before "                    ]"
$objEnd = $navText.LastIndexOf("}", $blockEnd) + 1

$newNavBlock = @"
                        {
                            "key":  "about",
                            "enTabTitle":  "Company",
                            "arTabTitle":  "$u_alManassa",
                            "enTitle":  "Company",
                            "arTitle":  "$u_alManassa",
                            "enDesc":  "Company information and legal policies",
                            "arDesc":  "$u_descAr",
                            "enHub":  "/about/",
                            "arHub":  "/ar/about/",
                            "enTools":  [
                                            {
                                                "url":  "/about/",
                                                "title":  "About DailyCalcHubs"
                                            },
                                            {
                                                "url":  "/contact/",
                                                "title":  "Contact & Support"
                                            },
                                            {
                                                "url":  "/disclaimer/",
                                                "title":  "Disclaimer"
                                            },
                                            {
                                                "url":  "/privacy-policy/",
                                                "title":  "Privacy Policy"
                                            },
                                            {
                                                "url":  "/terms/",
                                                "title":  "Terms of Service"
                                            }
                                        ],
                            "arTools":  [
                                            {
                                                "url":  "/ar/about/",
                                                "title":  "$u_hubAr"
                                            },
                                            {
                                                "url":  "/ar/contact/",
                                                "title":  "$u_contactAr"
                                            },
                                            {
                                                "url":  "/ar/disclaimer/",
                                                "title":  "$u_disclaimerAr"
                                            },
                                            {
                                                "url":  "/ar/privacy-policy/",
                                                "title":  "$u_privacyAr"
                                            },
                                            {
                                                "url":  "/ar/terms/",
                                                "title":  "$u_termsAr"
                                            }
                                        ]
                        }
"@

$updatedNav = $navText.Substring(0, $blockStart) + $newNavBlock + $navText.Substring($objEnd)

# Normalize line endings to CRLF
$updatedNav = $updatedNav.Replace("`r`n", "`n").Replace("`n", "`r`n")
$utf8Bom = New-Object System.Text.UTF8Encoding($true)
[System.IO.File]::WriteAllText($navPath, $updatedNav, $utf8Bom)
Write-Output "Successfully updated navigation-data.json"

# 2. Update mobile-nav.js
$jsPath = "mobile-nav.js"
$jsText = [System.IO.File]::ReadAllText($jsPath, [System.Text.Encoding]::UTF8)

# Locate the {"key":"about", ...} pattern in mobile-nav.js
$jsPattern = '\{"key":"about","enTabTitle":"About Us".*?"arTools":\[.*?\]\}'
$newJsAbout = '{"key":"about","enTabTitle":"Company","arTabTitle":"' + $u_alManassa + '","enTitle":"Company","arTitle":"' + $u_alManassa + '","enDesc":"Company information and legal policies","arDesc":"' + $u_descAr + '","enHub":"/about/","arHub":"/ar/about/","enTools":[{"url":"/about/","title":"About DailyCalcHubs"},{"url":"/contact/","title":"Contact & Support"},{"url":"/disclaimer/","title":"Disclaimer"},{"url":"/privacy-policy/","title":"Privacy Policy"},{"url":"/terms/","title":"Terms of Service"}],"arTools":[{"url":"/ar/about/","title":"' + $u_hubAr + '"},{"url":"/ar/contact/","title":"' + $u_contactAr + '"},{"url":"/ar/disclaimer/","title":"' + $u_disclaimerAr + '"},{"url":"/ar/privacy-policy/","title":"' + $u_privacyAr + '"},{"url":"/ar/terms/","title":"' + $u_termsAr + '"}]}'

if ($jsText -match $jsPattern) {
    $updatedJs = [System.Text.RegularExpressions.Regex]::Replace($jsText, $jsPattern, [System.Text.RegularExpressions.MatchEvaluator]{ return $newJsAbout })
    $updatedJs = $updatedJs.Replace("`r`n", "`n").Replace("`n", "`r`n")
    [System.IO.File]::WriteAllText($jsPath, $updatedJs, $utf8Bom)
    Write-Output "Successfully updated mobile-nav.js"
} else {
    throw "Could not match about category in mobile-nav.js"
}
