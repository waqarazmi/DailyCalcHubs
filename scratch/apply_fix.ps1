$filePath = "C:\Users\HP\.gemini\antigravity\scratch\DailyCalcHubs_Live\mobile-nav.js"
$bytes = [System.IO.File]::ReadAllBytes($filePath)
$hasBOM = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
$encoding = [System.Text.UTF8Encoding]::new($hasBOM)

$content = [System.IO.File]::ReadAllText($filePath, $encoding)

$target = @"
      if (isAboutPage) {
        // Target 8: About Us
        for (var i = 0; i < accItems.length; i++) {
          var aboutLink = accItems[i].querySelector('a[href="/about/"], a[href="/ar/about/"]');
          if (aboutLink) {
            targetItem = accItems[i];
            break;
          }
        }
      }
"@

$replacement = @"
      if (isAboutPage) {
        // Target 8: About Us
        for (var i = 0; i < accItems.length; i++) {
          if (accItems[i].getAttribute('data-cat') === 'about') {
            targetItem = accItems[i];
            break;
          }
        }
      }
"@

if (-not $content.Contains($target)) {
    # Try normalizing CRLF / LF
    $normContent = $content -replace "\r\n", "`n"
    $normTarget = $target -replace "\r\n", "`n"
    $normReplacement = $replacement -replace "\r\n", "`n"
    if ($normContent.Contains($normTarget)) {
        $normContent = $normContent.Replace($normTarget, $normReplacement)
        $finalContent = $normContent -replace "`n", "`r`n"
        [System.IO.File]::WriteAllText($filePath, $finalContent, $encoding)
        Write-Output "Successfully updated mobile-nav.js with CRLF."
    } else {
        throw "Target string not found in mobile-nav.js!"
    }
} else {
    $content = $content.Replace($target, $replacement)
    [System.IO.File]::WriteAllText($filePath, $content, $encoding)
    Write-Output "Successfully updated mobile-nav.js."
}
