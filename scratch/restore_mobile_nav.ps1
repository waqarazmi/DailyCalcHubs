$ErrorActionPreference = "Stop"

$content = [System.IO.File]::ReadAllText('mobile-nav.js', [System.Text.Encoding]::UTF8)

# 1. Update DCH_DEFAULT_NAV_DATA about category
$oldAboutCat = '{"key":"about","enTabTitle":"Company","arTabTitle":"\u0639\u0646 \u0627\u0644\u0645\u0646\u0635\u0629","enTitle":"Company","arTitle":"\u0639\u0646 \u0627\u0644\u0645\u0646\u0635\u0629","enDesc":"Company information and legal policies","arDesc":"\u0645\u0639\u0644\u0648\u0645\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0648\u0627\u0644\u0633\u064a\u0627\u0633\u0627\u062a \u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629","enHub":"/about/","arHub":"/ar/about/","enTools":[{"url":"/about/","title":"About DailyCalcHubs"},{"url":"/contact/","title":"Contact & Support"},{"url":"/disclaimer/","title":"Disclaimer"},{"url":"/privacy-policy/","title":"Privacy Policy"},{"url":"/terms/","title":"Terms of Service"}],"arTools":[{"url":"/ar/about/","title":"\u0639\u0646 \u062f\u064a\u0644\u064a \u0643\u0627\u0644\u0643 \u0647\u0628\u0632"},{"url":"/ar/contact/","title":"\u0627\u062a\u0635\u0644 \u0628\u0646\u0627 \u0648\u0627\u0644\u062f\u0639\u0645"},{"url":"/ar/disclaimer/","title":"\u0625\u062e\u0644\u0627\u0621 \u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629"},{"url":"/ar/privacy-policy/","title":"\u0633\u064a\u0627\u0633\u0629 \u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629"},{"url":"/ar/terms/","title":"\u0634\u0631\u0648\u0637 \u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645"}]}'

$newAboutCat = '{"key":"about","enTabTitle":"About Us","arTabTitle":"\u0645\u0646 \u0646\u062d\u0646","enTitle":"About Us","arTitle":"\u0645\u0646 \u0646\u062d\u0646","enDesc":"Company information and legal policies","arDesc":"\u0645\u0639\u0644\u0648\u0645\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0648\u0627\u0644\u0633\u064a\u0627\u0633\u0627\u062a \u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629","enHub":"/about/","arHub":"/ar/about/","enTools":[{"url":"/contact/","title":"Contact & Support"},{"url":"/disclaimer/","title":"Disclaimer"},{"url":"/privacy-policy/","title":"Privacy Policy"},{"url":"/terms/","title":"Terms of Service"}],"arTools":[{"url":"/ar/contact/","title":"\u0627\u062a\u0635\u0644 \u0628\u0646\u0627"},{"url":"/ar/disclaimer/","title":"\u0625\u062e\u0644\u0627\u0621 \u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629"},{"url":"/ar/privacy-policy/","title":"\u0633\u064a\u0627\u0633\u0629 \u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629"},{"url":"/ar/terms/","title":"\u0634\u0631\u0648\u0637 \u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645"}]}'

if (-not $content.Contains($oldAboutCat)) {
    throw "oldAboutCat target not found in mobile-nav.js"
}

$content = $content.Replace($oldAboutCat, $newAboutCat)

# 2. Update initAboutUsDropdown
$oldFunc = @'
  function initAboutUsDropdown() {
    var aboutDropdown = document.getElementById('aboutUsDropdown');
    if (!aboutDropdown) return;

    var aboutBtn = aboutDropdown.querySelector('.nav-dropdown-btn');
    if (aboutBtn) {
      if (aboutBtn.dataset.aboutInitialized === 'true') return;
      aboutBtn.dataset.aboutInitialized = 'true';

      aboutBtn.addEventListener('click', function(e) {
        e.stopPropagation();

        var exploreDropdown = document.getElementById('exploreToolsDropdown');
        var exploreBtn = document.getElementById('exploreToolsBtn');
        if (exploreDropdown) {
          exploreDropdown.classList.remove('active');
          if (exploreBtn) exploreBtn.setAttribute('aria-expanded', 'false');
        }

        var catDropdown = document.getElementById('currentCategoryDropdown');
        var catBtn = document.getElementById('currentCategoryBtn');
        if (catDropdown) {
          catDropdown.classList.remove('active');
          if (catBtn) catBtn.setAttribute('aria-expanded', 'false');
        }

        var isOpen = aboutDropdown.classList.contains('active');
        aboutDropdown.classList.toggle('active', !isOpen);
        aboutBtn.setAttribute('aria-expanded', String(!isOpen));
      });

      document.addEventListener('click', function(e) {
        if (!aboutDropdown.contains(e.target)) {
          aboutDropdown.classList.remove('active');
          aboutBtn.setAttribute('aria-expanded', 'false');
        }
      });

      document.addEventListener('keydown', function(e) {
        if (e.key === 'Escape') {
          aboutDropdown.classList.remove('active');
          aboutBtn.setAttribute('aria-expanded', 'false');
        }
      });
    }
  }
'@

$newFunc = @'
  function initAboutUsDropdown() {
    var aboutDropdown = document.getElementById('aboutUsDropdown');
    if (!aboutDropdown) return;

    var isAr = (document.documentElement.getAttribute('lang') === 'ar' || (window.location.pathname && window.location.pathname.indexOf('/ar/') === 0));
    var hubUrl = isAr ? '/ar/about/' : '/about/';
    var hubText = isAr ? '\u0645\u0646 \u0646\u062d\u0646' : 'About Us';
    var toggleLabel = isAr ? '\u0641\u062a\u062d \u0642\u0627\u0626\u0645\u0629 \u0645\u0646 \u0646\u062d\u0646' : 'Toggle About Us menu';

    // Upgrade static structure if not already split
    var existingHubLink = aboutDropdown.querySelector('.about-hub-link');
    var existingBtn = aboutDropdown.querySelector('.nav-dropdown-btn');

    if (!existingHubLink && existingBtn) {
      var isCurrent = (window.location.pathname === hubUrl || window.location.pathname === hubUrl.replace(/\/$/, ''));
      var newHubLink = document.createElement('a');
      newHubLink.href = hubUrl;
      newHubLink.className = isCurrent ? 'nav-link-item about-hub-link active' : 'nav-link-item about-hub-link';
      if (isCurrent) newHubLink.setAttribute('aria-current', 'page');
      newHubLink.textContent = hubText;

      var newArrowBtn = document.createElement('button');
      newArrowBtn.type = 'button';
      newArrowBtn.className = 'nav-dropdown-btn about-arrow-btn';
      newArrowBtn.setAttribute('aria-expanded', 'false');
      newArrowBtn.setAttribute('aria-haspopup', 'true');
      newArrowBtn.setAttribute('aria-label', toggleLabel);
      newArrowBtn.innerHTML = '<i class="fas fa-chevron-down nav-dropdown-arrow"></i>';

      existingBtn.parentNode.replaceChild(newArrowBtn, existingBtn);
      aboutDropdown.insertBefore(newHubLink, newArrowBtn);

      var menu = aboutDropdown.querySelector('.category-dropdown-menu');
      if (menu) {
        var menuLinks = menu.querySelectorAll('.category-dropdown-link');
        for (var m = 0; m < menuLinks.length; m++) {
          var href = menuLinks[m].getAttribute('href');
          if (href === hubUrl || href === '/about/' || href === '/about' || href === '/ar/about/' || href === '/ar/about') {
            menuLinks[m].parentNode.removeChild(menuLinks[m]);
          }
        }
      }
    }

    var aboutBtn = aboutDropdown.querySelector('.about-arrow-btn') || aboutDropdown.querySelector('.nav-dropdown-btn');
    if (aboutBtn) {
      if (aboutBtn.dataset.aboutInitialized === 'true') return;
      aboutBtn.dataset.aboutInitialized = 'true';

      aboutBtn.addEventListener('click', function(e) {
        e.stopPropagation();

        var exploreDropdown = document.getElementById('exploreToolsDropdown');
        var exploreBtn = document.getElementById('exploreToolsBtn');
        if (exploreDropdown) {
          exploreDropdown.classList.remove('active');
          if (exploreBtn) exploreBtn.setAttribute('aria-expanded', 'false');
        }

        var catDropdown = document.getElementById('currentCategoryDropdown');
        var catBtn = document.getElementById('currentCategoryBtn');
        if (catDropdown) {
          catDropdown.classList.remove('active');
          if (catBtn) catBtn.setAttribute('aria-expanded', 'false');
        }

        var isOpen = aboutDropdown.classList.contains('active');
        aboutDropdown.classList.toggle('active', !isOpen);
        aboutBtn.setAttribute('aria-expanded', String(!isOpen));
      });

      document.addEventListener('click', function(e) {
        if (!aboutDropdown.contains(e.target)) {
          aboutDropdown.classList.remove('active');
          aboutBtn.setAttribute('aria-expanded', 'false');
        }
      });

      document.addEventListener('keydown', function(e) {
        if (e.key === 'Escape') {
          aboutDropdown.classList.remove('active');
          aboutBtn.setAttribute('aria-expanded', 'false');
        }
      });
    }
  }
'@

# Normalize line endings for replacement
$oldFuncNorm = $oldFunc.Replace("`r`n", "`n")
$newFuncNorm = $newFunc.Replace("`r`n", "`n")
$contentNorm = $content.Replace("`r`n", "`n")

if (-not $contentNorm.Contains($oldFuncNorm)) {
    throw "oldFunc target not found in mobile-nav.js"
}

$contentNorm = $contentNorm.Replace($oldFuncNorm, $newFuncNorm)
$finalContent = $contentNorm.Replace("`n", "`r`n")

$utf8Bom = New-Object System.Text.UTF8Encoding($true)
[System.IO.File]::WriteAllText('mobile-nav.js', $finalContent, $utf8Bom)
Write-Output "Successfully updated mobile-nav.js"
