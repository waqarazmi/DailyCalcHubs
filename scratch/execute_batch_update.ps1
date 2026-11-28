$scratchDir = Join-Path (Get-Location) "scratch"
$files = Get-ChildItem -Recurse -Filter "*.html" | Where-Object { 
    (-not $_.FullName.StartsWith($scratchDir)) -and 
    ($_.Name -ne "404.html") -and 
    ($_.FullName -ne (Join-Path (Get-Location) "index.html")) -and 
    ($_.FullName -ne (Join-Path (Get-Location) "ar\index.html"))
}

Write-Output "Processing $($files.Count) HTML files..."

$updatedCount = 0
$failedFiles = [System.Collections.Generic.List[string]]::new()

foreach ($f in $files) {
    $bytes = [System.IO.File]::ReadAllBytes($f.FullName)
    $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
    $enc = if ($hasBom) { [System.Text.UTF8Encoding]::new($true) } else { [System.Text.UTF8Encoding]::new($false) }
    $content = [System.IO.File]::ReadAllText($f.FullName, $enc)
    $isArabic = ($f.FullName -match "\\ar\\")
    $hasCR = $content.Contains("`r`n")
    $nl = if ($hasCR) { "`r`n" } else { "`n" }

    $originalContent = $content

    # 1. Update <head> Consent Default State
    $headPattern = '(?s)<!-- Google Consent Mode v2 Default State -->\s*<script>\s*window\.dataLayer\s*=\s*window\.dataLayer\s*\|\|\s*\[\];\s*function\s+gtag\(\)\{dataLayer\.push\(arguments\);\}\s*gtag\(''consent'',\s*''default'',\s*\{\s*''ad_storage'':\s*''denied'',\s*''analytics_storage'':\s*''denied'',\s*''ad_user_data'':\s*''denied'',\s*''ad_personalization'':\s*''denied''\s*\}\);\s*</script>'

    $newHeadBlock = "<!-- Google Consent Mode v2 Region-Aware Default State -->" + $nl +
        "  <script>" + $nl +
        "    window.dataLayer = window.dataLayer || [];" + $nl +
        "    function gtag(){dataLayer.push(arguments);}" + $nl +
        "    gtag('consent', 'default', {" + $nl +
        "      'ad_storage': 'denied'," + $nl +
        "      'analytics_storage': 'denied'," + $nl +
        "      'ad_user_data': 'denied'," + $nl +
        "      'ad_personalization': 'denied'," + $nl +
        "      'region': ['AT', 'BE', 'BG', 'HR', 'CY', 'CZ', 'DK', 'EE', 'FI', 'FR', 'DE', 'GR', 'HU', 'IE', 'IT', 'LV', 'LT', 'LU', 'MT', 'NL', 'PL', 'PT', 'RO', 'SK', 'SI', 'ES', 'SE', 'IS', 'LI', 'NO', 'GB', 'CH']," + $nl +
        "      'wait_for_update': 500" + $nl +
        "    });" + $nl +
        "    gtag('consent', 'default', {" + $nl +
        "      'ad_storage': 'denied'," + $nl +
        "      'analytics_storage': 'granted'," + $nl +
        "      'ad_user_data': 'denied'," + $nl +
        "      'ad_personalization': 'denied'," + $nl +
        "      'wait_for_update': 500" + $nl +
        "    });" + $nl +
        "  </script>"

    if ($content -match $headPattern) {
        $content = [System.Text.RegularExpressions.Regex]::Replace($content, $headPattern, $newHeadBlock)
    } else {
        Write-Output "WARNING: Head pattern not matched in $($f.FullName)"
    }

    # 2. Update Footer with Cookie Settings Link (if not already present)
    if (-not $content.Contains('cookie-settings')) {
        if ($content -match '(?s)(<div class="footer-legal-links">[\s\S]*?)(</div>)') {
            $linkSnippet = if ($isArabic) {
                "          <span>|</span>" + $nl + "          <a href=""#cookie-settings"" data-cookie-settings>إعدادات ملفات تعريف الارتباط</a>" + $nl + "        "
            } else {
                "          <span>|</span>" + $nl + "          <a href=""#cookie-settings"" data-cookie-settings>Cookie Settings</a>" + $nl + "        "
            }
            # Insert before </div>
            $content = [System.Text.RegularExpressions.Regex]::Replace($content, '(?s)(<div class="footer-legal-links">[\s\S]*?)\s*(</div>)', ('$1' + $nl + $linkSnippet + '$2'))
        } elseif ($content -match '(?i)(<a href="[^"]*?/disclaimer/[^"]*?">.*?</a>\s*</li>)') {
            $liSnippet = if ($isArabic) {
                "          <li><a href=""#cookie-settings"" data-cookie-settings>إعدادات ملفات تعريف الارتباط</a></li>"
            } else {
                "          <li><a href=""#cookie-settings"" data-cookie-settings>Cookie Settings</a></li>"
            }
            $content = [System.Text.RegularExpressions.Regex]::Replace($content, '(?i)(<a href="[^"]*?/disclaimer/[^"]*?">.*?</a>\s*</li>)', ('$1' + $nl + $liSnippet))
        } else {
            Write-Output "WARNING: Could not find footer insertion point in $($f.FullName)"
            $failedFiles.Add($f.FullName)
        }
    }

    # 3. Privacy Policy Section 3 updates
    if ($f.FullName -match "\\privacy-policy\\index\.html$") {
        if ($isArabic) {
            $arPpOld = '(?s)<h3>نظام إدارة الموافقة \(Google Consent Mode v2\) وخيارات المستخدم</h3>\s*<p>تطبق DailyCalcHubs معيار <strong>Google Consent Mode v2</strong> مع ضوابط خصوصية صارمة:</p>\s*<ul>\s*<li><strong>الرفض الافتراضي المسبق:</strong>.*?</li>\s*<li><strong>خيار "الضرورية فقط":</strong>.*?</li>\s*<li><strong>خيار "قبول الكل":</strong>.*?</li>\s*</ul>'
            $arPpNew = "<h3>نظام إدارة الموافقة الإقليمي (Region-Aware Google Consent Mode v2) وخيارات المستخدم</h3>" + $nl +
                "      <p>تطبق DailyCalcHubs معيار <strong>Google Consent Mode v2 الإقليمي</strong> مع ضوابط خصوصية صارمة تراعي التشريعات المحلية والدولية:</p>" + $nl +
                "      <ul>" + $nl +
                "        <li><strong>زوار المملكة العربية السعودية والدول غير الأوروبية (المصالح المشروعة):</strong> وفقاً لنظام حماية البيانات الشخصية السعودي (PDPL، المرسوم الملكي م/19 المعدل بم/148، المادة 6(2) واللائحة التنفيذية المادة 16)، تعمل تحليلات الطرف الأول المجمعة (<code>analytics_storage</code>) وفق سند المصالح المشروعة لتحسين استقرار الأدوات ومراقبة كفاءتها الحسابية دون إزعاج الزائر بإشعارات متكررة، بينما تظل ملفات الإعلانات والتخصيص (<code>ad_storage</code> و<code>ad_user_data</code> و<code>ad_personalization</code>) في وضع الرفض الافتراضي حتى الموافقة.</li>" + $nl +
                "        <li><strong>زوار المنطقة الاقتصادية الأوروبية (EEA) والمملكة المتحدة وسويسرا (الموافقة المسبقة الإلزامية):</strong> امتثالاً للائحة الخصوصية الإلكترونية الأوروبية (المادة 5(3))، والنظام العام لحماية البيانات (GDPR)، وقواعد PECR البريطانية، تظل جميع ملفات تعريف الارتباط غير الضرورية (بما في ذلك التحليلات والإعلانات) مرفوضة مسبقاً (<code>'denied'</code>) حتى يمنح الزائر موافقته الصريحة عبر الإشعار.</li>" + $nl +
                "        <li><strong>خيار ""الضرورية فقط"":</strong> عند النقر على ""الضرورية فقط"" في أي وقت، يتم حجب التتبع غير الضروري برمجياً بالكامل؛ حيث يتم إيقاف تحليلات Google Analytics (<code>ga-disable-G-18Y3LNHDR8 = true</code>) وتجميد طلبات إعلانات Google AdSense مؤقتاً (<code>adsbygoogle.pauseAdRequests = 1</code>).</li>" + $nl +
                "        <li><strong>خيار ""قبول الكل"":</strong> عند اختيار ""قبول الكل""، تُحدّث إشارات الموافقة إلى وضع القبول (<code>'granted'</code>)، مما يسمح بجمع التحليلات المجهولة وتفعيل الإعلانات لدعم المنصة.</li>" + $nl +
                "      </ul>"
            if ($content -match $arPpOld) {
                $content = [System.Text.RegularExpressions.Regex]::Replace($content, $arPpOld, $arPpNew)
                Write-Output "Successfully updated Section 3 in ar/privacy-policy/index.html"
            }
        } else {
            $enPpOld = '(?s)<h3>Consent Mode v2 &amp; User Choices</h3>\s*<p>DailyCalcHubs implements <strong>Google Consent Mode v2</strong> with strict privacy safeguards:</p>\s*<ul>\s*<li><strong>Default Denied:</strong>.*?</li>\s*<li><strong>Essential Only:</strong>.*?</li>\s*<li><strong>Accept All:</strong>.*?</li>\s*</ul>'
            $enPpNew = "<h3>Region-Aware Consent Mode v2 &amp; User Choices</h3>" + $nl +
                "      <p>DailyCalcHubs implements a <strong>Region-Aware Google Consent Mode v2</strong> architecture designed to uphold statutory privacy standards across global jurisdictions while supporting free computational tools:</p>" + $nl +
                "      <ul>" + $nl +
                "        <li><strong>Saudi Arabia &amp; Non-EEA Visitors (Legitimate Interests):</strong> In accordance with the Saudi Personal Data Protection Law (PDPL, Royal Decree No. M/19 amended by M/148, Art. 6(2) and Executive Regulations Art. 16), first-party aggregated analytics (<code>analytics_storage</code>) operates under legitimate operational interests to monitor tool availability and calculate server performance without unnecessary banner friction. Third-party advertising cookies and profiling (<code>ad_storage</code>, <code>ad_user_data</code>, <code>ad_personalization</code>) remain denied by default until opted in.</li>" + $nl +
                "        <li><strong>European Economic Area (EEA), UK &amp; Switzerland (Prior Opt-In):</strong> In compliance with the EU ePrivacy Directive (Art. 5(3)), GDPR, UK PECR, and Swiss revFADP, all non-essential cookies (including analytics and advertising) remain strictly denied by default until affirmative consent is provided via the cookie banner.</li>" + $nl +
                "        <li><strong>Essential Only:</strong> Selecting ""Essential Only"" at any time suppresses all non-essential tracking globally. Google Analytics is deactivated (<code>ga-disable-G-18Y3LNHDR8 = true</code>) and Google AdSense ad requests are paused (<code>adsbygoogle.pauseAdRequests = 1</code>).</li>" + $nl +
                "        <li><strong>Accept All:</strong> Selecting ""Accept All"" grants consent for analytics and advertising cookies, supporting platform operations and continuous tool enhancements.</li>" + $nl +
                "      </ul>"
            if ($content -match $enPpOld) {
                $content = [System.Text.RegularExpressions.Regex]::Replace($content, $enPpOld, $enPpNew)
                Write-Output "Successfully updated Section 3 in privacy-policy/index.html"
            }
        }
    }

    if ($content -ne $originalContent) {
        [System.IO.File]::WriteAllText($f.FullName, $content, $enc)
        $updatedCount++
    }
}

Write-Output "Done! Updated files count: $updatedCount / $($files.Count)"
if ($failedFiles.Count -gt 0) {
    Write-Output "Failed files: $($failedFiles.Count)"
}
