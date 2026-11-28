$filePath = "mobile-nav.js"
$bytes = [System.IO.File]::ReadAllBytes($filePath)
$text = [System.Text.Encoding]::UTF8.GetString($bytes).TrimStart([char]0xFEFF)

# 1. Update isCurrentPage & define normUrl at top of scope
$oldTopPattern = '(\s*window\.DCH_NAV_DATA = window\.DCH_NAV_DATA \|\| DCH_DEFAULT_NAV_DATA;\r?\n\r?\n)(\s*function isCurrentPage\(targetUrl\) \{[\s\S]*?^\s*return true;\r?\n\s*\})'

$newTopCode = @'
  window.DCH_NAV_DATA = window.DCH_NAV_DATA || DCH_DEFAULT_NAV_DATA;

  function normUrl(u) {
    if (!u) return '';
    return (u.replace(/\/index\.html$/i, '').replace(/\/+$/, '') || '/').toLowerCase();
  }

  function isCurrentPage(targetUrl) {
    if (!targetUrl) return false;
    var rawLoc = (window.location.pathname || '') + (window.location.search || '');
    var locNoHash = rawLoc.split('#')[0];
    var targetNoHash = targetUrl.split('#')[0];

    var targetParts = targetNoHash.split('?');
    var targetPath = normUrl(targetParts[0]);
    var targetQuery = targetParts[1] ? targetParts[1].toLowerCase() : '';

    var locParts = locNoHash.split('?');
    var locPath = normUrl(locParts[0]);
    var locQuery = locParts[1] ? locParts[1].toLowerCase() : '';

    if (locPath !== targetPath) {
      return false;
    }

    if (targetQuery) {
      return locQuery === targetQuery || locQuery.indexOf(targetQuery) !== -1;
    }

    if (locQuery && locQuery.indexOf('duration=') !== -1) {
      return false;
    }

    return true;
  }
'@

if ($text -match $oldTopPattern) {
    $text = [System.Text.RegularExpressions.Regex]::Replace($text, $oldTopPattern, $newTopCode, [System.Text.RegularExpressions.RegexOptions]::Multiline)
    Write-Host "Step 1: Successfully added normUrl and updated isCurrentPage"
} else {
    Write-Error "Failed to match isCurrentPage block in mobile-nav.js"
    exit 1
}

# 2. Update hydrateNavMenu to include Overview in mobile accordion links
$oldMobAccPattern = '(\s*if \(mobItem\) \{\r?\n\s*var list = mobItem\.querySelector\(''\.mobile-acc-links-list''\);\r?\n\s*if \(list && list\.children\.length === 0\) \{\r?\n\s*var mobFrag = document\.createDocumentFragment\(\);\r?\n)(\s*tools\.forEach\(function\(t\) \{)'

$newMobAccCode = @'
$1          // Dedicated Hub Overview entry for calculator categories (excluding prayer & about)
          if (cat.key !== 'prayer' && cat.key !== 'about' && (cat.enHub || cat.arHub)) {
            var mobHubUrl = isAr ? cat.arHub : cat.enHub;
            var mobOverviewTitle = isAr ? '\u0646\u0638\u0631\u0629 \u0639\u0627\u0645\u0629' : 'Overview';
            var ovMob = document.createElement('a');
            ovMob.href = mobHubUrl;
            var isMobOvCurrent = isCurrentPage(mobHubUrl);
            ovMob.className = isMobOvCurrent ? 'mobile-acc-tool-link active' : 'mobile-acc-tool-link';
            if (isMobOvCurrent) {
              ovMob.setAttribute('aria-current', 'page');
            }
            ovMob.textContent = mobOverviewTitle;
            mobFrag.appendChild(ovMob);
          }

          tools.forEach(function(t) {
            var mobHubCheck = isAr ? cat.arHub : cat.enHub;
            if (mobHubCheck && normUrl(t.url) === normUrl(mobHubCheck)) return;
'@

if ($text -match $oldMobAccPattern) {
    $text = [System.Text.RegularExpressions.Regex]::Replace($text, $oldMobAccPattern, $newMobAccCode)
    Write-Host "Step 2: Successfully updated hydrateNavMenu with mobile Overview entry"
} else {
    Write-Error "Failed to match mobile accordion block in hydrateNavMenu"
    exit 1
}

# 3. Update hydrateCurrentCategoryDropdown to include Overview at top of menu and make it idempotent
$oldPopulatePattern = '(\s*// Populate or update menu links\r?\n\s*var menu = document\.getElementById\(''currentCategoryMenu''\);\r?\n\s*if \(menu\) \{\r?\n)(\s*menu\.innerHTML = ''''[\s\S]*?menu\.appendChild\(frag\);\r?\n\s*\})'

$newPopulateCode = @'
    // Populate or update menu links
    var menu = document.getElementById('currentCategoryMenu');
    if (menu) {
      var hubUrl = isAr ? targetCat.arHub : targetCat.enHub;
      var overviewTitle = isAr ? '\u0646\u0638\u0631\u0629 \u0639\u0627\u0645\u0629' : 'Overview';

      var existingLinks = menu.querySelectorAll('.category-dropdown-link');
      if (existingLinks.length > 0) {
        // Idempotent sync: update active classes on existing links without destroying DOM
        existingLinks.forEach(function(link) {
          var href = link.getAttribute('href');
          if (href && isCurrentPage(href)) {
            link.classList.add('active');
            link.setAttribute('aria-current', 'page');
          } else {
            link.classList.remove('active');
            link.removeAttribute('aria-current');
          }
        });
      } else {
        // Initial population
        menu.innerHTML = '';
        menu.setAttribute('aria-label', catTitle);
        var frag = document.createDocumentFragment();

        // 1. Dedicated Hub Overview entry at the top
        if (hubUrl) {
          var ovA = document.createElement('a');
          ovA.href = hubUrl;
          ovA.className = 'category-dropdown-link';
          ovA.setAttribute('role', 'menuitem');

          if (isCurrentPage(hubUrl)) {
            ovA.classList.add('active');
            ovA.setAttribute('aria-current', 'page');
          }

          var ovBullet = document.createElement('span');
          ovBullet.className = 'category-dropdown-bullet';

          var ovText = document.createElement('span');
          ovText.className = 'category-dropdown-text';
          ovText.textContent = overviewTitle;

          ovA.appendChild(ovBullet);
          ovA.appendChild(ovText);
          frag.appendChild(ovA);
        }

        // 2. Child tools
        tools.forEach(function(t) {
          if (hubUrl && normUrl(t.url) === normUrl(hubUrl)) return;

          var a = document.createElement('a');
          a.href = t.url;
          a.className = 'category-dropdown-link';
          a.setAttribute('role', 'menuitem');

          if (isCurrentPage(t.url)) {
            a.classList.add('active');
            a.setAttribute('aria-current', 'page');
          }

          var bullet = document.createElement('span');
          bullet.className = 'category-dropdown-bullet';

          var text = document.createElement('span');
          text.className = 'category-dropdown-text';
          text.textContent = t.title;

          a.appendChild(bullet);
          a.appendChild(text);
          frag.appendChild(a);
        });

        menu.appendChild(frag);
      }
    }
'@

if ($text -match $oldPopulatePattern) {
    $text = [System.Text.RegularExpressions.Regex]::Replace($text, $oldPopulatePattern, $newPopulateCode)
    Write-Host "Step 3: Successfully updated hydrateCurrentCategoryDropdown with Overview entry and idempotent sync"
} else {
    Write-Error "Failed to match menu population block in hydrateCurrentCategoryDropdown"
    exit 1
}

# 4. Add syncIqamaNavDuration, hookIqamaDuration, and early hydration before initAll
$oldInitPattern = '(\s*function initAll\(\) \{\r?\n\s*hydrateNavMenu\(window\.DCH_NAV_DATA\);[\s\S]*?^\}\r?\n\r?\n\s*if \(document\.readyState === ''loading''\) \{[\s\S]*?^\}\(\)\);)'

$newInitCode = @'
  function syncIqamaNavDuration(months) {
    if (!months) return;
    var rawPath = window.location.pathname || '';
    var cleanPath = normUrl(rawPath);
    if (cleanPath !== '/saudi-iqama-calculator' && cleanPath !== '/ar/saudi-iqama-calculator') {
      return;
    }

    var durStr = 'duration=' + months;

    // 1. Desktop dropdown links
    var menu = document.getElementById('currentCategoryMenu');
    if (menu) {
      var links = menu.querySelectorAll('.category-dropdown-link');
      links.forEach(function(link) {
        var href = link.getAttribute('href') || '';
        if (href.indexOf(durStr) !== -1) {
          link.classList.add('active');
          link.setAttribute('aria-current', 'page');
        } else {
          link.classList.remove('active');
          link.removeAttribute('aria-current');
        }
      });
    }

    // 2. Mobile accordion links
    var mobItem = document.querySelector('.mobile-accordion-item[data-cat="iqama"]');
    if (mobItem) {
      var mobLinks = mobItem.querySelectorAll('.mobile-acc-tool-link');
      mobLinks.forEach(function(link) {
        var href = link.getAttribute('href') || '';
        if (href.indexOf(durStr) !== -1) {
          link.classList.add('active');
          link.setAttribute('aria-current', 'page');
        } else {
          link.classList.remove('active');
          link.removeAttribute('aria-current');
        }
      });
    }
  }
  window.syncIqamaNavDuration = syncIqamaNavDuration;

  function hookIqamaDuration() {
    var rawPath = window.location.pathname || '';
    var cleanPath = normUrl(rawPath);
    if (cleanPath !== '/saudi-iqama-calculator' && cleanPath !== '/ar/saudi-iqama-calculator') {
      return;
    }

    // Hook select element
    var durSel = document.getElementById('iqamaDuration');
    if (durSel && !durSel.dataset.navSyncHooked) {
      durSel.dataset.navSyncHooked = 'true';
      durSel.addEventListener('change', function() {
        syncIqamaNavDuration(parseInt(this.value, 10));
      });
    }

    // Hook chip buttons click delegation
    if (!document.documentElement.dataset.iqamaNavClickHooked) {
      document.documentElement.dataset.iqamaNavClickHooked = 'true';
      document.addEventListener('click', function(e) {
        var chip = e.target.closest('.amount-chip-btn');
        if (chip) {
          var onclick = chip.getAttribute('onclick') || '';
          var m = onclick.match(/setIqamaDuration\((\d+)\)/);
          if (m) {
            syncIqamaNavDuration(parseInt(m[1], 10));
          }
        }
      });
    }

    // Hook global function setIqamaDuration if defined
    if (typeof window.setIqamaDuration === 'function' && !window.setIqamaDuration._navHooked) {
      var origSet = window.setIqamaDuration;
      window.setIqamaDuration = function(months) {
        origSet.apply(this, arguments);
        syncIqamaNavDuration(months);
      };
      window.setIqamaDuration._navHooked = true;
    }

    // Hook browser popstate
    if (!window._iqamaPopstateHooked) {
      window._iqamaPopstateHooked = true;
      window.addEventListener('popstate', function() {
        try {
          var params = new URLSearchParams(window.location.search);
          var dur = params.get('duration') || params.get('months');
          if (dur) {
            syncIqamaNavDuration(parseInt(dur, 10));
          } else {
            // Restore Overview
            var menu = document.getElementById('currentCategoryMenu');
            if (menu) {
              var links = menu.querySelectorAll('.category-dropdown-link');
              links.forEach(function(link, idx) {
                if (idx === 0) {
                  link.classList.add('active');
                  link.setAttribute('aria-current', 'page');
                } else {
                  link.classList.remove('active');
                  link.removeAttribute('aria-current');
                }
              });
            }
            var mobItem = document.querySelector('.mobile-accordion-item[data-cat="iqama"]');
            if (mobItem) {
              var mobLinks = mobItem.querySelectorAll('.mobile-acc-tool-link');
              mobLinks.forEach(function(link, idx) {
                if (idx === 0) {
                  link.classList.add('active');
                  link.setAttribute('aria-current', 'page');
                } else {
                  link.classList.remove('active');
                  link.removeAttribute('aria-current');
                }
              });
            }
          }
        } catch (e) {}
      });
    }
  }

  // Early hydration: if the header navigation is already in the DOM, hydrate immediately
  function tryEarlyHydrate() {
    var aboutDropdown = document.getElementById('aboutUsDropdown');
    var nav = document.querySelector('.main-navigation');
    if (aboutDropdown || nav) {
      hydrateCurrentCategoryDropdown(window.DCH_NAV_DATA);
      initCategoryDropdown();
    }
  }

  // Attempt early hydration synchronously as soon as script evaluates
  tryEarlyHydrate();

  function initAll() {
    hydrateNavMenu(window.DCH_NAV_DATA);
    hydrateCurrentCategoryDropdown(window.DCH_NAV_DATA);
    initExploreDropdown();
    initCategoryDropdown();
    initAboutUsDropdown();
    initMobileNav();
    fetchRemoteNavData();
    hookIqamaDuration();
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initAll);
  } else {
    initAll();
  }
})();
'@

if ($text -match $oldInitPattern) {
    $text = [System.Text.RegularExpressions.Regex]::Replace($text, $oldInitPattern, $newInitCode, [System.Text.RegularExpressions.RegexOptions]::Multiline)
    Write-Host "Step 4: Successfully added syncIqamaNavDuration, hookIqamaDuration, and early hydration"
} else {
    Write-Error "Failed to match initAll block in mobile-nav.js"
    exit 1
}

# Write back to mobile-nav.js with UTF-8
[System.IO.File]::WriteAllText($filePath, $text, [System.Text.Encoding]::UTF8)
Write-Host "mobile-nav.js updated successfully!"
