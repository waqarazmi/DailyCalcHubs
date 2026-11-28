$enc = [System.Text.UTF8Encoding]::new($true)
$text = [System.IO.File]::ReadAllText('ar/index.html', $enc)

$headTarget = "<!-- Google Consent Mode v2 Default State -->"
$idx = $text.IndexOf($headTarget)

$headEndTarget = "  </script>`r`n  <!-- Google AdSense -->"
$endIdx = $text.IndexOf($headEndTarget, $idx)

if ($idx -ge 0 -and $endIdx -ge 0) {
    $lineStart = $text.LastIndexOf("`n", $idx) + 1
    $oldHeadBlock = $text.Substring($lineStart, ($endIdx + "  </script>`r`n".Length) - $lineStart)
    Write-Output "Old head block length: $($oldHeadBlock.Length)"
    
    $newHeadBlock = "    <!-- Google Consent Mode v2 Region-Aware Default State -->`r`n  <script>`r`n    window.dataLayer = window.dataLayer || [];`r`n    function gtag(){dataLayer.push(arguments);}`r`n    gtag('consent', 'default', {`r`n      'ad_storage': 'denied',`r`n      'analytics_storage': 'denied',`r`n      'ad_user_data': 'denied',`r`n      'ad_personalization': 'denied',`r`n      'region': ['AT', 'BE', 'BG', 'HR', 'CY', 'CZ', 'DK', 'EE', 'FI', 'FR', 'DE', 'GR', 'HU', 'IE', 'IT', 'LV', 'LT', 'LU', 'MT', 'NL', 'PL', 'PT', 'RO', 'SK', 'SI', 'ES', 'SE', 'IS', 'LI', 'NO', 'GB', 'CH'],`r`n      'wait_for_update': 500`r`n    });`r`n    gtag('consent', 'default', {`r`n      'ad_storage': 'denied',`r`n      'analytics_storage': 'granted',`r`n      'ad_user_data': 'denied',`r`n      'ad_personalization': 'denied',`r`n      'wait_for_update': 500`r`n    });`r`n  </script>`r`n"
    
    $text = $text.Remove($lineStart, $oldHeadBlock.Length).Insert($lineStart, $newHeadBlock)
    [System.IO.File]::WriteAllText('ar/index.html', $text, $enc)
    Write-Output "Updated ar/index.html head successfully!"
}
