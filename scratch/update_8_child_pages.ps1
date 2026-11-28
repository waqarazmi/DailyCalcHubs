$pagesConfig = @(
    @{
        Path = "contact/index.html"
        ActiveSlug = "/contact/"
        IsAr = $false
        HasBom = $true
    },
    @{
        Path = "disclaimer/index.html"
        ActiveSlug = "/disclaimer/"
        IsAr = $false
        HasBom = $true
    },
    @{
        Path = "privacy-policy/index.html"
        ActiveSlug = "/privacy-policy/"
        IsAr = $false
        HasBom = $false
    },
    @{
        Path = "terms/index.html"
        ActiveSlug = "/terms/"
        IsAr = $false
        HasBom = $true
    },
    @{
        Path = "ar/contact/index.html"
        ActiveSlug = "/ar/contact/"
        IsAr = $true
        HasBom = $true
    },
    @{
        Path = "ar/disclaimer/index.html"
        ActiveSlug = "/ar/disclaimer/"
        IsAr = $true
        HasBom = $true
    },
    @{
        Path = "ar/privacy-policy/index.html"
        ActiveSlug = "/ar/privacy-policy/"
        IsAr = $true
        HasBom = $false
    },
    @{
        Path = "ar/terms/index.html"
        ActiveSlug = "/ar/terms/"
        IsAr = $true
        HasBom = $true
    }
)

$arContactText = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u062a\u0648\u0627\u0635\u0644\u0020\u0648\u0627\u0644\u062f\u0639\u0645")
$arDisclaimerText = [System.Text.RegularExpressions.Regex]::Unescape("\u0625\u062e\u0644\u0627\u0621\u0020\u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629")
$arPrivacyText = [System.Text.RegularExpressions.Regex]::Unescape("\u0633\u064a\u0627\u0633\u0629\u0020\u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629")
$arTermsText = [System.Text.RegularExpressions.Regex]::Unescape("\u0634\u0631\u0648\u0637\u060c\u0020\u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645").Replace([char]0x060C, [char]0x0000).Trim()
# Arabic terms title in navigation: شروط الاستخدام
$arTermsText = [System.Text.RegularExpressions.Regex]::Unescape("\u0634\u0631\u0648\u0637\u0020\u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645")
$arHubText = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646\u0020\u0646\u062d\u0646")
$arArrowLabel = [System.Text.RegularExpressions.Regex]::Unescape("\u0641\u062a\u062d\u0020\u0642\u0627\u0626\u0645\u0629\u0020\u0645\u0646\u0620\u0646\u062d\u0646")

foreach ($item in $pagesConfig) {
    $filePath = $item.Path
    Write-Output "Processing $filePath..."
    $bytes = [System.IO.File]::ReadAllBytes($filePath)
    $text = [System.Text.Encoding]::UTF8.GetString($bytes)
    if ($item.HasBom) {
        $text = $text.TrimStart([char]0xFEFF)
    }

    # Match existing #aboutUsDropdown block
    $regex = '(?s)<div class="nav-dropdown-item category-dropdown-item" id="aboutUsDropdown">.*?</div>\s*</div>'
    if (-not ($text -match $regex)) {
        Write-Error "aboutUsDropdown not found in $filePath"
        continue
    }

    $isAr = $item.IsAr
    $activeSlug = $item.ActiveSlug

    if (-not $isAr) {
        $cActive = if ($activeSlug -eq "/contact/") { ' class="category-dropdown-link active" aria-current="page"' } else { ' class="category-dropdown-link"' }
        $dActive = if ($activeSlug -eq "/disclaimer/") { ' class="category-dropdown-link active" aria-current="page"' } else { ' class="category-dropdown-link"' }
        $pActive = if ($activeSlug -eq "/privacy-policy/") { ' class="category-dropdown-link active" aria-current="page"' } else { ' class="category-dropdown-link"' }
        $tActive = if ($activeSlug -eq "/terms/") { ' class="category-dropdown-link active" aria-current="page"' } else { ' class="category-dropdown-link"' }

        $replacement = @"
<div class="nav-dropdown-item category-dropdown-item" id="aboutUsDropdown">
            <a href="/about/" class="nav-link-item about-hub-link active">About Us</a>
            <button type="button" class="nav-dropdown-btn about-arrow-btn" aria-expanded="false" aria-haspopup="true" aria-label="Toggle About Us menu">
              <i class="fas fa-chevron-down nav-dropdown-arrow"></i>
            </button>
            <div class="category-dropdown-menu" role="menu">
              <a href="/contact/"$cActive role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Contact &amp; Support</span>
              </a>
              <a href="/disclaimer/"$dActive role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Disclaimer</span>
              </a>
              <a href="/privacy-policy/"$pActive role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Privacy Policy</span>
              </a>
              <a href="/terms/"$tActive role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">Terms of Service</span>
              </a>
            </div>
          </div>
"@
    } else {
        $cActive = if ($activeSlug -eq "/ar/contact/") { ' class="category-dropdown-link active" aria-current="page"' } else { ' class="category-dropdown-link"' }
        $dActive = if ($activeSlug -eq "/ar/disclaimer/") { ' class="category-dropdown-link active" aria-current="page"' } else { ' class="category-dropdown-link"' }
        $pActive = if ($activeSlug -eq "/ar/privacy-policy/") { ' class="category-dropdown-link active" aria-current="page"' } else { ' class="category-dropdown-link"' }
        $tActive = if ($activeSlug -eq "/ar/terms/") { ' class="category-dropdown-link active" aria-current="page"' } else { ' class="category-dropdown-link"' }

        $replacement = @"
<div class="nav-dropdown-item category-dropdown-item" id="aboutUsDropdown">
            <a href="/ar/about/" class="nav-link-item about-hub-link active">$arHubText</a>
            <button type="button" class="nav-dropdown-btn about-arrow-btn" aria-expanded="false" aria-haspopup="true" aria-label="$arArrowLabel">
              <i class="fas fa-chevron-down nav-dropdown-arrow"></i>
            </button>
            <div class="category-dropdown-menu" role="menu">
              <a href="/ar/contact/"$cActive role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">$arContactText</span>
              </a>
              <a href="/ar/disclaimer/"$dActive role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">$arDisclaimerText</span>
              </a>
              <a href="/ar/privacy-policy/"$pActive role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">$arPrivacyText</span>
              </a>
              <a href="/ar/terms/"$tActive role="menuitem">
                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">$arTermsText</span>
              </a>
            </div>
          </div>
"@
    }

    # Match the line endings of the original matched block
    $matched = [System.Text.RegularExpressions.Regex]::Match($text, $regex).Value
    $isMatchedCrlf = $matched.Contains("`r`n")
    if ($isMatchedCrlf) {
        $replacementClean = $replacement.Replace("`r`n", "`n").Replace("`n", "`r`n")
    } else {
        $replacementClean = $replacement.Replace("`r`n", "`n")
    }

    $newText = [System.Text.RegularExpressions.Regex]::Replace($text, $regex, $replacementClean, 1)

    $encoding = New-Object System.Text.UTF8Encoding($item.HasBom)
    [System.IO.File]::WriteAllText($filePath, $newText, $encoding)
    Write-Output "Successfully updated $filePath"
}
