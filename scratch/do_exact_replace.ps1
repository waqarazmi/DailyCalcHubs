$enc = [System.Text.UTF8Encoding]::new($false)
$text = [System.IO.File]::ReadAllText('index.html', $enc)

$startStr = "  <script>`r`n    function initCookieConsent() {"
$endStr = "    initCookieConsent();`r`n    }`r`n  </script>`r`n  <!-- Popular Calculators Anchor Interceptor -->"

$startIdx = $text.IndexOf($startStr)
$endIdx = $text.IndexOf($endStr)

Write-Output "startIdx: $startIdx"
Write-Output "endIdx: $endIdx"

if ($startIdx -ge 0 -and $endIdx -ge 0) {
    $fullOldBlock = $text.Substring($startIdx, ($endIdx + $endStr.Length - $startIdx) - "  <!-- Popular Calculators Anchor Interceptor -->".Length)
    Write-Output "Length of old block: $($fullOldBlock.Length)"
    
    $newBlock = "  <script>`r`n    function handleCookieChoice(choice) {`r`n      if (window.DailyCalcHubsCookies && typeof window.DailyCalcHubsCookies.choose === 'function') {`r`n        window.DailyCalcHubsCookies.choose(choice);`r`n      } else if (window.DailyCalcHubsConsent && typeof window.DailyCalcHubsConsent.applyConsent === 'function') {`r`n        window.DailyCalcHubsConsent.applyConsent(choice);`r`n      }`r`n    }`r`n  </script>`r`n"
    
    $updated = $text.Remove($startIdx, $fullOldBlock.Length).Insert($startIdx, $newBlock)
    [System.IO.File]::WriteAllText('index.html', $updated, $enc)
    Write-Output "Updated index.html successfully!"
}
