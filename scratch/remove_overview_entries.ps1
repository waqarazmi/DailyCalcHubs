$ErrorActionPreference = "Stop"

$filePath = "c:\Users\HP\.gemini\antigravity\scratch\DailyCalcHubs_Live\mobile-nav.js"
$content = [System.IO.File]::ReadAllText($filePath, [System.Text.Encoding]::UTF8)

# 1. In hydrateNavMenu: Remove Overview from mobile accordion list
$target1 = @"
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
"@

$replace1 = @"
          tools.forEach(function(t) {
            var a = document.createElement('a');
"@

$idx1 = $content.IndexOf($target1)
if ($idx1 -lt 0) {
    # Check if target1 has LF vs CRLF
    $target1Crlf = $target1.Replace("`n", "`r`n").Replace("`r`r`n", "`r`n")
    $target1Lf = $target1.Replace("`r`n", "`n")
    $idx1 = $content.IndexOf($target1Crlf)
    if ($idx1 -ge 0) { $target1 = $target1Crlf }
    else {
        $idx1 = $content.IndexOf($target1Lf)
        if ($idx1 -ge 0) { $target1 = $target1Lf }
        else { throw "Target 1 not found in mobile-nav.js" }
    }
}
$content = $content.Substring(0, $idx1) + $replace1 + $content.Substring($idx1 + $target1.Length)
Write-Output "Applied Modification 1 (Removed Overview from mobile accordion)"

# 2. In hydrateCurrentCategoryDropdown: Remove Overview from dropdown menu
$target2 = @"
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
"@

$replace2 = @"
    // Populate or update menu links
    var menu = document.getElementById('currentCategoryMenu');
    if (menu) {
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

        tools.forEach(function(t) {
          var a = document.createElement('a');
"@

$idx2 = $content.IndexOf($target2)
if ($idx2 -lt 0) {
    $target2Crlf = $target2.Replace("`n", "`r`n").Replace("`r`r`n", "`r`n")
    $target2Lf = $target2.Replace("`r`n", "`n")
    $idx2 = $content.IndexOf($target2Crlf)
    if ($idx2 -ge 0) { $target2 = $target2Crlf }
    else {
        $idx2 = $content.IndexOf($target2Lf)
        if ($idx2 -ge 0) { $target2 = $target2Lf }
        else { throw "Target 2 not found in mobile-nav.js" }
    }
}
$content = $content.Substring(0, $idx2) + $replace2 + $content.Substring($idx2 + $target2.Length)
Write-Output "Applied Modification 2 (Removed Overview from desktop dropdown)"

# 3. In hookIqamaDuration popstate: restore active state based on isCurrentPage rather than idx === 0
$target3 = @"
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
"@

$replace3 = @"
            // Restore active state based on current page
            var menu = document.getElementById('currentCategoryMenu');
            if (menu) {
              var links = menu.querySelectorAll('.category-dropdown-link');
              links.forEach(function(link) {
                var href = link.getAttribute('href');
                if (href && isCurrentPage(href)) {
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
              mobLinks.forEach(function(link) {
                var href = link.getAttribute('href');
                if (href && isCurrentPage(href)) {
                  link.classList.add('active');
                  link.setAttribute('aria-current', 'page');
                } else {
                  link.classList.remove('active');
                  link.removeAttribute('aria-current');
                }
              });
            }
"@

$idx3 = $content.IndexOf($target3)
if ($idx3 -lt 0) {
    $target3Crlf = $target3.Replace("`n", "`r`n").Replace("`r`r`n", "`r`n")
    $target3Lf = $target3.Replace("`r`n", "`n")
    $idx3 = $content.IndexOf($target3Crlf)
    if ($idx3 -ge 0) { $target3 = $target3Crlf }
    else {
        $idx3 = $content.IndexOf($target3Lf)
        if ($idx3 -ge 0) { $target3 = $target3Lf }
        else { throw "Target 3 not found in mobile-nav.js" }
    }
}
$content = $content.Substring(0, $idx3) + $replace3 + $content.Substring($idx3 + $target3.Length)
Write-Output "Applied Modification 3 (Cleaned popstate restore in hookIqamaDuration)"

[System.IO.File]::WriteAllText($filePath, $content, [System.Text.Encoding]::UTF8)
Write-Output "Successfully updated mobile-nav.js with UTF-8 encoding."
