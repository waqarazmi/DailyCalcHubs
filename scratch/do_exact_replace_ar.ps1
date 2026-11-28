$enc = [System.Text.UTF8Encoding]::new($true)
$text = [System.IO.File]::ReadAllText('ar/index.html', $enc)

# 1. Update Head
$oldHead = "    <!-- Google Consent Mode v2 Default State -->`r`n  <script>`r`n    window.dataLayer = window.dataLayer || [];`r`n    function gtag(){dataLayer.push(arguments);}`r`n    gtag('consent', 'default', {`r`n      'ad_storage': 'denied',`r`n      'analytics_storage': 'denied',`r`n      'ad_user_data': 'denied',`r`n      'ad_personalization': 'denied'`r`n    });`r`n  </script>"

$newHead = "    <!-- Google Consent Mode v2 Region-Aware Default State -->`r`n  <script>`r`n    window.dataLayer = window.dataLayer || [];`r`n    function gtag(){dataLayer.push(arguments);}`r`n    gtag('consent', 'default', {`r`n      'ad_storage': 'denied',`r`n      'analytics_storage': 'denied',`r`n      'ad_user_data': 'denied',`r`n      'ad_personalization': 'denied',`r`n      'region': ['AT', 'BE', 'BG', 'HR', 'CY', 'CZ', 'DK', 'EE', 'FI', 'FR', 'DE', 'GR', 'HU', 'IE', 'IT', 'LV', 'LT', 'LU', 'MT', 'NL', 'PL', 'PT', 'RO', 'SK', 'SI', 'ES', 'SE', 'IS', 'LI', 'NO', 'GB', 'CH'],`r`n      'wait_for_update': 500`r`n    });`r`n    gtag('consent', 'default', {`r`n      'ad_storage': 'denied',`r`n      'analytics_storage': 'granted',`r`n      'ad_user_data': 'denied',`r`n      'ad_personalization': 'denied',`r`n      'wait_for_update': 500`r`n    });`r`n  </script>"

if ($text.Contains($oldHead)) {
    $text = $text.Replace($oldHead, $newHead)
    Write-Output "Replaced head in ar/index.html"
} else {
    Write-Output "oldHead not found in ar/index.html"
}

# 2. Update inline script
$startStr = "  <script>`r`n    function initCookieConsent() {"
$endStr = "    initCookieConsent();`r`n    }`r`n  </script>`r`n"

$startIdx = $text.IndexOf($startStr)
$endIdx = $text.IndexOf($endStr, $startIdx)

Write-Output "ar startIdx: $startIdx"
Write-Output "ar endIdx: $endIdx"

if ($startIdx -ge 0 -and $endIdx -ge 0) {
    $fullOldBlock = $text.Substring($startIdx, ($endIdx + $endStr.Length - $startIdx))
    Write-Output "ar Length of old block: $($fullOldBlock.Length)"
    
    $newBlock = "  <script>`r`n    function handleCookieChoice(choice) {`r`n      if (window.DailyCalcHubsCookies && typeof window.DailyCalcHubsCookies.choose === 'function') {`r`n        window.DailyCalcHubsCookies.choose(choice);`r`n      } else if (window.DailyCalcHubsConsent && typeof window.DailyCalcHubsConsent.applyConsent === 'function') {`r`n        window.DailyCalcHubsConsent.applyConsent(choice);`r`n      }`r`n    }`r`n  </script>`r`n"
    
    $text = $text.Remove($startIdx, $fullOldBlock.Length).Insert($startIdx, $newBlock)
    Write-Output "Updated inline script in ar/index.html"
} else {
    Write-Output "Could not find script block indices in ar/index.html"
}

[System.IO.File]::WriteAllText('ar/index.html', $text, $enc)
