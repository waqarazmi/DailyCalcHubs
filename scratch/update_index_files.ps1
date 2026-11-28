$enc = [System.Text.UTF8Encoding]::new($false)

function Update-IndexFiles {
    # 1. Update index.html inline script
    $indexPath = "C:\Users\HP\.gemini\antigravity\scratch\DailyCalcHubs_Live\index.html"
    $c = [System.IO.File]::ReadAllText($indexPath, $enc)
    
    $oldBlock = @"
  <script>
    function initCookieConsent() {
      try {
        if (!localStorage.getItem('dch_cookie_consent')) {
          const banner = document.getElementById('cookieConsentBanner');
          if (banner) banner.style.display = 'block';
        }
      } catch (e) {}
    }
    function handleCookieChoice(choice) {
      if (window.DailyCalcHubsCookies && typeof window.DailyCalcHubsCookies.choose === 'function') {
        window.DailyCalcHubsCookies.choose(choice);
      } else if (window.DailyCalcHubsConsent && typeof window.DailyCalcHubsConsent.applyConsent === 'function') {
        window.DailyCalcHubsConsent.applyConsent(choice);
      } else {
        try {
          localStorage.setItem('dch_cookie_consent', choice);
          if (choice === 'essential') {
            window['ga-disable-G-18Y3LNHDR8'] = true;
            window.adsbygoogle = window.adsbygoogle || [];
            window.adsbygoogle.pauseAdRequests = 1;
            if (typeof gtag === 'function') {
              gtag('consent', 'update', {
                'ad_storage': 'denied',
                'analytics_storage': 'denied',
                'ad_user_data': 'denied',
                'ad_personalization': 'denied'
              });
            }
          } else if (choice === 'all') {
            window['ga-disable-G-18Y3LNHDR8'] = false;
            window.adsbygoogle = window.adsbygoogle || [];
            window.adsbygoogle.pauseAdRequests = 0;
            if (typeof gtag === 'function') {
              gtag('consent', 'update', {
                'ad_storage': 'granted',
                'analytics_storage': 'granted',
                'ad_user_data': 'granted',
                'ad_personalization': 'granted'
              });
            }
          }
        } catch (e) {}
        const banner = document.getElementById('cookieConsentBanner');
        if (banner) banner.style.display = 'none';
      }
    }
    if (document.readyState === 'loading') {
      document.addEventListener('DOMContentLoaded', initCookieConsent);
    } else {
      initCookieConsent();
    }
  </script>
"@

    $newBlock = @"
  <script>
    function handleCookieChoice(choice) {
      if (window.DailyCalcHubsCookies && typeof window.DailyCalcHubsCookies.choose === 'function') {
        window.DailyCalcHubsCookies.choose(choice);
      } else if (window.DailyCalcHubsConsent && typeof window.DailyCalcHubsConsent.applyConsent === 'function') {
        window.DailyCalcHubsConsent.applyConsent(choice);
      }
    }
  </script>
"@

    # Normalize line endings for replacement
    $cNorm = $c -replace "\r\n", "`n"
    $oldNorm = $oldBlock -replace "\r\n", "`n"
    $newNorm = $newBlock -replace "\r\n", "`n"

    if ($cNorm.Contains($oldNorm)) {
        $cNorm = $cNorm.Replace($oldNorm, $newNorm)
        # Restore CRLF
        $cFinal = $cNorm -replace "`n", "`r\n"
        [System.IO.File]::WriteAllText($indexPath, $cFinal, $enc)
        Write-Output "Successfully updated index.html inline script"
    } else {
        Write-Output "Could not find oldBlock in index.html"
    }

    # 2. Update ar/index.html head and inline script
    $arIndexPath = "C:\Users\HP\.gemini\antigravity\scratch\DailyCalcHubs_Live\ar\index.html"
    $ar = [System.IO.File]::ReadAllText($arIndexPath, $enc)
    $arNorm = $ar -replace "\r\n", "`n"

    $oldArHead = @"
    <!-- Google Consent Mode v2 Default State -->
  <script>
    window.dataLayer = window.dataLayer || [];
    function gtag(){dataLayer.push(arguments);}
    gtag('consent', 'default', {
      'ad_storage': 'denied',
      'analytics_storage': 'denied',
      'ad_user_data': 'denied',
      'ad_personalization': 'denied'
    });
  </script>
"@

    $newArHead = @"
    <!-- Google Consent Mode v2 Region-Aware Default State -->
  <script>
    window.dataLayer = window.dataLayer || [];
    function gtag(){dataLayer.push(arguments);}
    gtag('consent', 'default', {
      'ad_storage': 'denied',
      'analytics_storage': 'denied',
      'ad_user_data': 'denied',
      'ad_personalization': 'denied',
      'region': ['AT', 'BE', 'BG', 'HR', 'CY', 'CZ', 'DK', 'EE', 'FI', 'FR', 'DE', 'GR', 'HU', 'IE', 'IT', 'LV', 'LT', 'LU', 'MT', 'NL', 'PL', 'PT', 'RO', 'SK', 'SI', 'ES', 'SE', 'IS', 'LI', 'NO', 'GB', 'CH'],
      'wait_for_update': 500
    });
    gtag('consent', 'default', {
      'ad_storage': 'denied',
      'analytics_storage': 'granted',
      'ad_user_data': 'denied',
      'ad_personalization': 'denied',
      'wait_for_update': 500
    });
  </script>
"@

    $oldArHeadNorm = $oldArHead -replace "\r\n", "`n"
    $newArHeadNorm = $newArHead -replace "\r\n", "`n"

    if ($arNorm.Contains($oldArHeadNorm)) {
        $arNorm = $arNorm.Replace($oldArHeadNorm, $newArHeadNorm)
        Write-Output "Successfully updated ar/index.html head snippet"
    } else {
        Write-Output "Could not find oldArHead in ar/index.html"
    }

    if ($arNorm.Contains($oldNorm)) {
        $arNorm = $arNorm.Replace($oldNorm, $newNorm)
        Write-Output "Successfully updated ar/index.html inline script"
    } else {
        Write-Output "Could not find oldNorm in ar/index.html"
    }

    $arFinal = $arNorm -replace "`n", "`r\n"
    [System.IO.File]::WriteAllText($arIndexPath, $arFinal, $enc)
}

Update-IndexFiles
