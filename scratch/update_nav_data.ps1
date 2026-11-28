# Update navigation-data.json and mobile-nav.js
$ErrorActionPreference = "Stop"

# 1. Update navigation-data.json
$navPath = "navigation-data.json"
$navContent = [System.IO.File]::ReadAllText($navPath, [System.Text.Encoding]::UTF8)

$oldAboutRegex = '(?s)\{\s*"key":\s*"about",\s*"enTabTitle":\s*"About Us",\s*"arTabTitle":\s*"من نحن",\s*"enTitle":\s*"About Us",\s*"arTitle":\s*"من نحن",\s*"enDesc":\s*"Company information and legal policies",\s*"arDesc":\s*"معلومات الشركة والسياسات القانونية",\s*"enHub":\s*"/about/",\s*"arHub":\s*"/ar/about/",\s*"enTools":\s*\[\s*\{\s*"url":\s*"/about/",\s*"title":\s*"About Us"\s*\},\s*\{\s*"url":\s*"/contact/",\s*"title":\s*"Contact"\s*\},\s*\{\s*"url":\s*"/disclaimer/",\s*"title":\s*"Disclaimer"\s*\},\s*\{\s*"url":\s*"/privacy-policy/",\s*"title":\s*"Privacy Policy"\s*\},\s*\{\s*"url":\s*"/terms/",\s*"title":\s*"Terms of Use"\s*\}\s*\],\s*"arTools":\s*\[\s*\{\s*"url":\s*"/ar/about/",\s*"title":\s*"من نحن"\s*\},\s*\{\s*"url":\s*"/ar/contact/",\s*"title":\s*"اتصل بنا"\s*\},\s*\{\s*"url":\s*"/ar/disclaimer/",\s*"title":\s*"إخلاء المسؤولية"\s*\},\s*\{\s*"url":\s*"/ar/privacy-policy/",\s*"title":\s*"سياسة الخصوصية"\s*\},\s*\{\s*"url":\s*"/ar/terms/",\s*"title":\s*"شروط الاستخدام"\s*\}\s*\]\s*\}'

$newAboutBlock = @"
{
                            "key":  "about",
                            "enTabTitle":  "Company",
                            "arTabTitle":  "عن المنصة",
                            "enTitle":  "Company",
                            "arTitle":  "عن المنصة",
                            "enDesc":  "Company information and legal policies",
                            "arDesc":  "معلومات الشركة والسياسات القانونية",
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
                                                "title":  "عن ديلي كالك هبز"
                                            },
                                            {
                                                "url":  "/ar/contact/",
                                                "title":  "اتصل بنا والدعم"
                                            },
                                            {
                                                "url":  "/ar/disclaimer/",
                                                "title":  "إخلاء المسؤولية"
                                            },
                                            {
                                                "url":  "/ar/privacy-policy/",
                                                "title":  "سياسة الخصوصية"
                                            },
                                            {
                                                "url":  "/ar/terms/",
                                                "title":  "شروط الاستخدام"
                                            }
                                        ]
                        }
"@

if ($navContent -match $oldAboutRegex) {
    $navContent = [System.Text.RegularExpressions.Regex]::Replace($navContent, $oldAboutRegex, $newAboutBlock.Trim())
    # Keep UTF8 with BOM
    $utf8Bom = New-Object System.Text.UTF8Encoding($true)
    [System.IO.File]::WriteAllText($navPath, $navContent, $utf8Bom)
    Write-Output "SUCCESS: navigation-data.json updated."
} else {
    Write-Error "Could not match oldAboutRegex in navigation-data.json!"
}

# 2. Update mobile-nav.js
$jsPath = "mobile-nav.js"
$jsContent = [System.IO.File]::ReadAllText($jsPath, [System.Text.Encoding]::UTF8)

$oldJsSnippet = '{"key":"about","enTabTitle":"About Us","arTabTitle":"من نحن","enTitle":"About Us","arTitle":"من نحن","enDesc":"Company information and legal policies","arDesc":"معلومات الشركة والسياسات القانونية","enHub":"/about/","arHub":"/ar/about/","enTools":[{"url":"/about/","title":"About Us"},{"url":"/contact/","title":"Contact"},{"url":"/disclaimer/","title":"Disclaimer"},{"url":"/privacy-policy/","title":"Privacy Policy"},{"url":"/terms/","title":"Terms of Use"}],"arTools":[{"url":"/ar/about/","title":"من نحن"},{"url":"/ar/contact/","title":"اتصل بنا"},{"url":"/ar/disclaimer/","title":"إخلاء المسؤولية"},{"url":"/ar/privacy-policy/","title":"سياسة الخصوصية"},{"url":"/ar/terms/","title":"شروط الاستخدام"}]}'

$newJsSnippet = '{"key":"about","enTabTitle":"Company","arTabTitle":"عن المنصة","enTitle":"Company","arTitle":"عن المنصة","enDesc":"Company information and legal policies","arDesc":"معلومات الشركة والسياسات القانونية","enHub":"/about/","arHub":"/ar/about/","enTools":[{"url":"/about/","title":"About DailyCalcHubs"},{"url":"/contact/","title":"Contact & Support"},{"url":"/disclaimer/","title":"Disclaimer"},{"url":"/privacy-policy/","title":"Privacy Policy"},{"url":"/terms/","title":"Terms of Service"}],"arTools":[{"url":"/ar/about/","title":"عن ديلي كالك هبز"},{"url":"/ar/contact/","title":"اتصل بنا والدعم"},{"url":"/ar/disclaimer/","title":"إخلاء المسؤولية"},{"url":"/ar/privacy-policy/","title":"سياسة الخصوصية"},{"url":"/ar/terms/","title":"شروط الاستخدام"}]}'

if ($jsContent.Contains($oldJsSnippet)) {
    $jsContent = $jsContent.Replace($oldJsSnippet, $newJsSnippet)
    $utf8Bom = New-Object System.Text.UTF8Encoding($true)
    [System.IO.File]::WriteAllText($jsPath, $jsContent, $utf8Bom)
    Write-Output "SUCCESS: mobile-nav.js updated."
} else {
    Write-Error "Could not find oldJsSnippet in mobile-nav.js!"
}
