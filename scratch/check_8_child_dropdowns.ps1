$enChildPages = @("contact/index.html", "disclaimer/index.html", "privacy-policy/index.html", "terms/index.html")
$arChildPages = @("ar/contact/index.html", "ar/disclaimer/index.html", "ar/privacy-policy/index.html", "ar/terms/index.html")

foreach ($p in $enChildPages) {
    $c = Get-Content -Raw -Encoding UTF8 $p
    if ($c -match '(?s)(<div class="nav-dropdown-item category-dropdown-item" id="aboutUsDropdown">.*?</div>\s*</div>)') {
        Write-Output "=== EN: $p ==="
        Write-Output $matches[1]
    }
}

foreach ($p in $arChildPages) {
    $c = Get-Content -Raw -Encoding UTF8 $p
    if ($c -match '(?s)(<div class="nav-dropdown-item category-dropdown-item" id="aboutUsDropdown">.*?</div>\s*</div>)') {
        Write-Output "=== AR: $p ==="
        Write-Output $matches[1]
    }
}
