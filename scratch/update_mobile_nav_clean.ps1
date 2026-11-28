$filePath = "mobile-nav.js"
$bytes = [System.IO.File]::ReadAllBytes($filePath)
$text = [System.Text.Encoding]::UTF8.GetString($bytes).TrimStart([char]0xFEFF)

$arOldContact = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u062a\u0635\u0644\u0020\u0628\u0646\u0627")
$arNewContact = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u062a\u0648\u0627\u0635\u0644\u0020\u0648\u0627\u0644\u062f\u0639\u0645")
$arHubText = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646\u0020\u0646\u062d\u0646")
$arToggleLabel = [System.Text.RegularExpressions.Regex]::Unescape("\u0641\u062a\u062d\u0020\u0642\u0627\u0626\u0645\u0629\u0020\u0645\u0646\u0020\u0646\u062d\u0646")

# 1. Update DCH_DEFAULT_NAV_DATA
$targetJson = '{"url":"/ar/contact/","title":"' + $arOldContact + '"}'
$replacementJson = '{"url":"/ar/contact/","title":"' + $arNewContact + '"}'

if (-not $text.Contains($targetJson)) {
    Write-Error "Target JSON not found in mobile-nav.js"
    exit 1
}
$text = $text.Replace($targetJson, $replacementJson)
Write-Output "Successfully updated DCH_DEFAULT_NAV_DATA in mobile-nav.js"

# 2. Update initAboutUsDropdown
# We match from 'function initAboutUsDropdown() {' up to 'function initAll() {'
$targetFnPattern = '(?s)function initAboutUsDropdown\(\) \{.*?function initAll\(\)'

$lines = @(
    "function initAboutUsDropdown() {",
    "    var aboutDropdown = document.getElementById('aboutUsDropdown');",
    "    if (!aboutDropdown) return;",
    "",
    "    var isAr = (document.documentElement.getAttribute('lang') === 'ar' || (window.location.pathname && window.location.pathname.indexOf('/ar/') === 0));",
    "    var hubUrl = isAr ? '/ar/about/' : '/about/';",
    "    var hubText = isAr ? '" + $arHubText + "' : 'About Us';",
    "    var toggleLabel = isAr ? '" + $arToggleLabel + "' : 'Toggle About Us menu';",
    "",
    "    var rawPath = window.location.pathname || '';",
    "    var cleanPath = (rawPath.replace(/\/index\.html$/i, '').replace(/\/+$/, '') || '/').toLowerCase();",
    "",
    "    var aboutGroupEn = ['/about', '/contact', '/disclaimer', '/privacy-policy', '/terms'];",
    "    var aboutGroupAr = ['/ar/about', '/ar/contact', '/ar/disclaimer', '/ar/privacy-policy', '/ar/terms'];",
    "    var isAboutGroupActive = isAr ? (aboutGroupAr.indexOf(cleanPath) !== -1) : (aboutGroupEn.indexOf(cleanPath) !== -1);",
    "    var isExactHub = isAr ? (cleanPath === '/ar/about') : (cleanPath === '/about');",
    "",
    "    // Upgrade static structure if not already split",
    "    var existingHubLink = aboutDropdown.querySelector('.about-hub-link');",
    "    var existingBtn = aboutDropdown.querySelector('.nav-dropdown-btn');",
    "",
    "    if (!existingHubLink && existingBtn) {",
    "      var newHubLink = document.createElement('a');",
    "      newHubLink.href = hubUrl;",
    "      newHubLink.className = isAboutGroupActive ? 'nav-link-item about-hub-link active' : 'nav-link-item about-hub-link';",
    "      if (isExactHub) newHubLink.setAttribute('aria-current', 'page');",
    "      newHubLink.textContent = hubText;",
    "",
    "      var newArrowBtn = document.createElement('button');",
    "      newArrowBtn.type = 'button';",
    "      newArrowBtn.className = 'nav-dropdown-btn about-arrow-btn';",
    "      newArrowBtn.setAttribute('aria-expanded', 'false');",
    "      newArrowBtn.setAttribute('aria-haspopup', 'true');",
    "      newArrowBtn.setAttribute('aria-label', toggleLabel);",
    "      newArrowBtn.innerHTML = '<i class=""fas fa-chevron-down nav-dropdown-arrow""></i>';",
    "",
    "      existingBtn.parentNode.replaceChild(newArrowBtn, existingBtn);",
    "      aboutDropdown.insertBefore(newHubLink, newArrowBtn);",
    "",
    "      var menu = aboutDropdown.querySelector('.category-dropdown-menu');",
    "      if (menu) {",
    "        var menuLinks = menu.querySelectorAll('.category-dropdown-link');",
    "        for (var m = 0; m < menuLinks.length; m++) {",
    "          var href = menuLinks[m].getAttribute('href');",
    "          if (href === hubUrl || href === '/about/' || href === '/about' || href === '/ar/about/' || href === '/ar/about') {",
    "            menuLinks[m].parentNode.removeChild(menuLinks[m]);",
    "          }",
    "        }",
    "      }",
    "    } else if (existingHubLink) {",
    "      if (isAboutGroupActive) {",
    "        existingHubLink.classList.add('active');",
    "        if (isExactHub) {",
    "          existingHubLink.setAttribute('aria-current', 'page');",
    "        } else {",
    "          existingHubLink.removeAttribute('aria-current');",
    "        }",
    "      } else {",
    "        existingHubLink.classList.remove('active');",
    "        existingHubLink.removeAttribute('aria-current');",
    "      }",
    "    }",
    "",
    "    // Ensure child menu links have correct text and active state",
    "    var menuEl = aboutDropdown.querySelector('.category-dropdown-menu');",
    "    if (menuEl) {",
    "      var childLinks = menuEl.querySelectorAll('.category-dropdown-link');",
    "      for (var c = 0; c < childLinks.length; c++) {",
    "        var childHref = childLinks[c].getAttribute('href') || '';",
    "        var childClean = (childHref.replace(/\/index\.html$/i, '').replace(/\/+$/, '') || '').toLowerCase();",
    "        if (isAr && childClean === '/ar/contact') {",
    "          var textEl = childLinks[c].querySelector('.category-dropdown-text');",
    "          if (textEl) textEl.textContent = '" + $arNewContact + "';",
    "        } else if (!isAr && childClean === '/contact') {",
    "          var textElEn = childLinks[c].querySelector('.category-dropdown-text');",
    "          if (textElEn) textElEn.textContent = 'Contact & Support';",
    "        }",
    "        if (childClean && childClean === cleanPath) {",
    "          childLinks[c].classList.add('active');",
    "          childLinks[c].setAttribute('aria-current', 'page');",
    "        } else {",
    "          childLinks[c].classList.remove('active');",
    "          childLinks[c].removeAttribute('aria-current');",
    "        }",
    "      }",
    "    }",
    "",
    "    var aboutBtn = aboutDropdown.querySelector('.about-arrow-btn') || aboutDropdown.querySelector('.nav-dropdown-btn');",
    "    if (aboutBtn) {",
    "      if (aboutBtn.dataset.aboutInitialized === 'true') return;",
    "      aboutBtn.dataset.aboutInitialized = 'true';",
    "",
    "      aboutBtn.addEventListener('click', function(e) {",
    "        e.stopPropagation();",
    "",
    "        var exploreDropdown = document.getElementById('exploreToolsDropdown');",
    "        var exploreBtn = document.getElementById('exploreToolsBtn');",
    "        if (exploreDropdown) {",
    "          exploreDropdown.classList.remove('active');",
    "          if (exploreBtn) exploreBtn.setAttribute('aria-expanded', 'false');",
    "        }",
    "",
    "        var catDropdown = document.getElementById('currentCategoryDropdown');",
    "        var catBtn = document.getElementById('currentCategoryBtn');",
    "        if (catDropdown) {",
    "          catDropdown.classList.remove('active');",
    "          if (catBtn) catBtn.setAttribute('aria-expanded', 'false');",
    "        }",
    "",
    "        var isOpen = aboutDropdown.classList.contains('active');",
    "        aboutDropdown.classList.toggle('active', !isOpen);",
    "        aboutBtn.setAttribute('aria-expanded', String(!isOpen));",
    "      });",
    "",
    "      document.addEventListener('click', function(e) {",
    "        if (!aboutDropdown.contains(e.target)) {",
    "          aboutDropdown.classList.remove('active');",
    "          aboutBtn.setAttribute('aria-expanded', 'false');",
    "        }",
    "      });",
    "",
    "      document.addEventListener('keydown', function(e) {",
    "        if (e.key === 'Escape') {",
    "          aboutDropdown.classList.remove('active');",
    "          aboutBtn.setAttribute('aria-expanded', 'false');",
    "        }",
    "      });",
    "    }",
    "  }",
    "",
    "  function initAll()"
)

$replacementBlock = ($lines -join "`r`n")
$text = [System.Text.RegularExpressions.Regex]::Replace($text, $targetFnPattern, $replacementBlock)

$utf8WithBom = New-Object System.Text.UTF8Encoding($true)
[System.IO.File]::WriteAllText($filePath, $text, $utf8WithBom)
Write-Output "Successfully updated mobile-nav.js cleanly"
