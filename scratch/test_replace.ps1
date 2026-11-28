$encNoBom = [System.Text.UTF8Encoding]::new($false)
$encWithBom = [System.Text.UTF8Encoding]::new($true)

# 1. Update index.html
$indexPath = "index.html"
$c = [System.IO.File]::ReadAllText($indexPath, $encNoBom)

$oldHead = @"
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

$newHead = @"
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

$oldScript = @"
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

$newScript = @"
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

if ($c.Contains($oldHead)) {
    $c = $c.Replace($oldHead, $newHead)
    Write-Output "Replaced head in index.html"
} else {
    Write-Output "Could not find oldHead in index.html"
}

if ($c.Contains($oldScript)) {
    $c = $c.Replace($oldScript, $newScript)
    Write-Output "Replaced script in index.html"
} else {
    Write-Output "Could not find oldScript in index.html"
}

[System.IO.File]::WriteAllText($indexPath, $c, $encNoBom)

# 2. Update ar/index.html
$arIndexPath = "ar/index.html"
$ar = [System.IO.File]::ReadAllText($arIndexPath, $encWithBom)

if ($ar.Contains($oldHead)) {
    $ar = $ar.Replace($oldHead, $newHead)
    Write-Output "Replaced head in ar/index.html"
} else {
    Write-Output "Could not find oldHead in ar/index.html"
}

if ($ar.Contains($oldScript)) {
    $ar = $ar.Replace($oldScript, $newScript)
    Write-Output "Replaced script in ar/index.html"
} else {
    Write-Output "Could not find oldScript in ar/index.html"
}

[System.IO.File]::WriteAllText($arIndexPath, $ar, $encWithBom)
