$filePath = "mobile-nav.js"
$bytes = [System.IO.File]::ReadAllBytes($filePath)
$text = [System.Text.Encoding]::UTF8.GetString($bytes).TrimStart([char]0xFEFF)

# 1. Update isCurrentPage & define normUrl
$target1 = "  function isCurrentPage(targetUrl) {"
$idx1 = $text.IndexOf($target1)
if ($idx1 -eq -1) {
    Write-Error "Target 1 not found"
    exit 1
}

# Find the end of isCurrentPage: "  function hydrateNavMenu(data) {"
$target1End = "  function hydrateNavMenu(data) {"
$idx1End = $text.IndexOf($target1End)
if ($idx1End -eq -1) {
    Write-Error "Target 1 End not found"
    exit 1
}

$replacement1 = @"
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

"@

$text = $text.Substring(0, $idx1) + $replacement1 + $text.Substring($idx1End)
Write-Host "Step 1 OK: normUrl and isCurrentPage updated"

# 2. Update mobile accordion in hydrateNavMenu
$target2 = "tools.forEach(function(t) {"
# We want the second occurrence of tools.forEach (the first is for desktop mega panel, the second is for mobile accordion)
$idx2Desktop = $text.IndexOf($target2)
$idx2Mobile = $text.IndexOf($target2, $idx2Desktop + 1)
if ($idx2Mobile -eq -1) {
    Write-Error "Target 2 (Mobile tools.forEach) not found"
    exit 1
}

# The mobile block starts after `var mobFrag = document.createDocumentFragment();`
$target2Frag = "var mobFrag = document.createDocumentFragment();"
$idx2Frag = $text.IndexOf($target2Frag)
if ($idx2Frag -eq -1) {
    Write-Error "Target 2 Frag not found"
    exit 1
}

$target2End = "list.appendChild(mobFrag);"
$idx2End = $text.IndexOf($target2End, $idx2Frag)
if ($idx2End -eq -1) {
    Write-Error "Target 2 End not found"
    exit 1
}

$replacement2 = @"
          // Dedicated Hub Overview entry for calculator categories (excluding prayer & about)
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

            var a = document.createElement('a');
            a.href = t.url;
            var isCurrent = isCurrentPage(t.url);
            a.className = isCurrent ? 'mobile-acc-tool-link active' : 'mobile-acc-tool-link';
            if (isCurrent) {
              a.setAttribute('aria-current', 'page');
            }
            a.textContent = t.title;
            mobFrag.appendChild(a);
          });
          
"@

$text = $text.Substring(0, $idx2Frag + $target2Frag.Length) + "`r`n" + $replacement2 + $text.Substring($idx2End)
Write-Host "Step 2 OK: mobile accordion Overview added"

# 3. Update currentCategoryMenu in hydrateCurrentCategoryDropdown
$target3Start = "// Populate or update menu links"
$idx3Start = $text.IndexOf($target3Start)
if ($idx3Start -eq -1) {
    Write-Error "Target 3 Start not found"
    exit 1
}

$target3End = "initCategoryDropdown();"
# Find the initCategoryDropdown() call inside hydrateCurrentCategoryDropdown
$idx3End = $text.IndexOf($target3End, $idx3Start)
if ($idx3End -eq -1) {
    Write-Error "Target 3 End not found"
    exit 1
}

$replacement3 = @"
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

    
"@

$text = $text.Substring(0, $idx3Start) + $replacement3 + $text.Substring($idx3End)
Write-Host "Step 3 OK: hydrateCurrentCategoryDropdown updated with Overview and idempotent sync"

# 4. Update initAll block and add duration sync + early hydration
$target4 = "  function initAll() {"
$idx4 = $text.IndexOf($target4)
if ($idx4 -eq -1) {
    Write-Error "Target 4 not found"
    exit 1
}

$replacement4 = @"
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
"@

$text = $text.Substring(0, $idx4) + $replacement4
Write-Host "Step 4 OK: initAll, duration sync, and early hydration added"

# Save file
[System.IO.File]::WriteAllText($filePath, $text, [System.Text.Encoding]::UTF8)
Write-Host "SUCCESS: mobile-nav.js fully updated!"
