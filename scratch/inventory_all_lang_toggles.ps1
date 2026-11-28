$ErrorActionPreference = "Stop"

$workspaceRoot = Split-Path -Parent $PSScriptRoot
$allHtmlFiles = Get-ChildItem -Path $workspaceRoot -Filter *.html -Recurse | Where-Object { $_.FullName -notlike "*\DailyCalcHubs_Live\scratch\*" -and $_.FullName -notlike "*\.system_generated\*" }

$results = @()

foreach ($file in $allHtmlFiles) {
    $relPath = $file.FullName.Substring($workspaceRoot.Length).Replace("\", "/")
    $content = [System.IO.File]::ReadAllText($file.FullName, [System.Text.Encoding]::UTF8)

    # Determine canonical page URL from file path
    $pageUrl = $relPath
    if ($pageUrl -match "^/(.*)index\.html$") {
        $pageUrl = "/" + $Matches[1]
    }
    if (-not $pageUrl.EndsWith("/") -and -not ($pageUrl -match "\.[a-zA-Z0-9]+$")) {
        $pageUrl += "/"
    }
    if ($pageUrl -eq "/index.html") { $pageUrl = "/" }

    # Extract html lang
    $htmlLang = ""
    if ($content -match '<html[^>]*lang="([^"]+)"') {
        $htmlLang = $Matches[1]
    }

    # Extract Title
    $title = ""
    if ($content -match '<title>([^<]+)</title>') {
        $title = $Matches[1].Trim()
    }

    # Extract Canonical
    $canonical = ""
    if ($content -match '<link[^>]*rel="canonical"[^>]*href="([^"]+)"') {
        $canonical = $Matches[1]
    }

    # Extract hreflang="ar"
    $hreflangAr = ""
    if ($content -match '<link[^>]*hreflang="ar"[^>]*href="([^"]+)"') {
        $hreflangAr = $Matches[1]
    }

    # Extract hreflang="en"
    $hreflangEn = ""
    if ($content -match '<link[^>]*hreflang="en"[^>]*href="([^"]+)"') {
        $hreflangEn = $Matches[1]
    }

    # Extract desktop lang-switch-btn
    # Pattern: <a[^>]*class="[^"]*lang-switch-btn[^"]*"[^>]*href="([^"]+)" or href="..." class="...lang-switch-btn..."
    $langSwitchBtns = @()
    $regex = [regex]'<a\s+[^>]*class="[^"]*lang-switch-btn[^"]*"[^>]*>'
    $matches = $regex.Matches($content)
    foreach ($m in $matches) {
        $tag = $m.Value
        if ($tag -match 'href="([^"]+)"') {
            $langSwitchBtns += $Matches[1]
        }
    }

    # Also search inverted attribute order: href before class
    $regex2 = [regex]'<a\s+[^>]*href="([^"]+)"[^>]*class="[^"]*lang-switch-btn[^"]*"[^>]*>'
    $matches2 = $regex2.Matches($content)
    foreach ($m in $matches2) {
        $langSwitchBtns += $m.Groups[1].Value
    }

    # De-duplicate while preserving order
    $distinctBtns = @()
    foreach ($b in $langSwitchBtns) {
        if ($distinctBtns -notcontains $b) { $distinctBtns += $b }
    }

    $desktopBtn = if ($distinctBtns.Count -gt 0) { $distinctBtns[0] } else { $null }
    $mobileBtn = if ($distinctBtns.Count -gt 1) { $distinctBtns[1] } elseif ($distinctBtns.Count -gt 0) { $distinctBtns[0] } else { $null }

    $results += [PSCustomObject]@{
        RelPath = $relPath
        PageUrl = $pageUrl
        HtmlLang = $htmlLang
        Title = $title
        Canonical = $canonical
        HreflangAr = $hreflangAr
        HreflangEn = $hreflangEn
        BtnCount = $distinctBtns.Count
        DesktopBtnHref = $desktopBtn
        MobileBtnHref = $mobileBtn
    }
}

$results | Export-Csv -Path "$PSScriptRoot\page_inventory_raw.csv" -NoTypeInformation -Encoding UTF8
Write-Output "Scanned $($results.Count) HTML files. Exported to scratch\page_inventory_raw.csv"
