$ErrorActionPreference = "Stop"

$u_alManassa = [System.Text.RegularExpressions.Regex]::Unescape("\u0639\u0646 \u0627\u0644\u0645\u0646\u0635\u0629")
$u_hubAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0639\u0646 \u062f\u064a\u0644\u064a \u0643\u0627\u0644\u0643 \u0647\u0628\u0632")
$u_contactAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u062a\u0635\u0644 \u0628\u0646\u0627 \u0648\u0627\u0644\u062f\u0639\u0645")
$u_disclaimerAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0625\u062e\u0644\u0627\u0621 \u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629")
$u_privacyAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0633\u064a\u0627\u0633\u0629 \u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629")
$u_termsAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0634\u0631\u0648\u0637 \u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645")
$u_descAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0639\u0644\u0648\u0645\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0648\u0627\u0644\u0633\u064a\u0627\u0633\u0627\u062a \u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629")

$navPath = "navigation-data.json"
$navText = [System.IO.File]::ReadAllText($navPath, [System.Text.Encoding]::UTF8)

# Marker for the start of about category
$aboutMarker = '"key":  "about",'
$idx = $navText.IndexOf($aboutMarker)
if ($idx -lt 0) {
    throw "Could not find $aboutMarker in $navPath"
}

# The block starts with "                        {" before "key":  "about",
$blockStart = $navText.LastIndexOf("                        {", $idx)
if ($blockStart -lt 0) {
    throw "Could not locate block start in $navPath"
}

# The block ends right before the closing "                    ]`r`n}"
$closingMarker = "                    ]`r`n}"
$blockEnd = $navText.IndexOf($closingMarker, $idx)
if ($blockEnd -lt 0) {
    # Try LF
    $closingMarker = "                    ]`n}"
    $blockEnd = $navText.IndexOf($closingMarker, $idx)
}
if ($blockEnd -lt 0) {
    throw "Could not locate closing marker in $navPath"
}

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
                        }`r`n
"@

$updatedNav = $navText.Substring(0, $blockStart) + $newNavBlock + $navText.Substring($blockEnd)

# Normalize line endings to CRLF
$updatedNav = $updatedNav.Replace("`r`n", "`n").Replace("`n", "`r`n")
$utf8Bom = New-Object System.Text.UTF8Encoding($true)
[System.IO.File]::WriteAllText($navPath, $updatedNav, $utf8Bom)
Write-Output "Successfully updated navigation-data.json"
