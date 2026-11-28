$workspace = (Get-Location).Path

# Discover all index.html files excluding scratch and .git
$allIndexFiles = Get-ChildItem -Path $workspace -Recurse -Filter "index.html" | Where-Object {
    $_.FullName -notmatch '\\DailyCalcHubs_Live\\scratch\\' -and $_.FullName -notmatch '\\\.git\\'
}

Write-Output "Auditing $($allIndexFiles.Count) index.html files across repository..."

$results = @()

foreach ($file in $allIndexFiles) {
    $relPath = $file.FullName.Substring($workspace.Length).Replace('\', '/').TrimStart('/')
    
    # Skip root homepages from breadcrumb requirement (they are the root)
    $isRootHome = ($relPath -eq "index.html" -or $relPath -eq "ar/index.html")

    $bytes = [System.IO.File]::ReadAllBytes($file.FullName)
    $content = [System.Text.Encoding]::UTF8.GetString($bytes)

    # 1. Canonical URL
    $canonical = ""
    if ($content -match '<link\s+rel=["\x27]canonical["\x27]\s+href=["\x27]([^"\x27]+)["\x27]') {
        $canonical = $matches[1]
    } elseif ($content -match '<link\s+href=["\x27]([^"\x27]+)["\x27]\s+rel=["\x27]canonical["\x27]') {
        $canonical = $matches[1]
    }

    # 2. Language
    $lang = "en"
    if ($content -match '<html[^>]*lang=["\x27]([^"\x27]+)["\x27]') {
        $lang = $matches[1].ToLower()
    } elseif ($relPath.StartsWith("ar/")) {
        $lang = "ar"
    }

    # 3. Determine Page Category and Type
    $category = ""
    $pageType = ""

    if ($isRootHome) {
        $category = "homepage"
        $pageType = "Homepage"
    } elseif ($relPath -eq "about/index.html") {
        $category = "about"
        $pageType = "About Us Hub"
    } elseif ($relPath -eq "ar/about/index.html") {
        $category = "about"
        $pageType = "About Us Hub"
    } elseif ($relPath -match '^(ar/)?(contact|disclaimer|privacy-policy|terms)/index\.html$') {
        $category = "about"
        $pageType = "Institutional Child"
    } elseif ($relPath -match '^(ar/)?prayer-times/index\.html$') {
        $category = "prayer"
        $pageType = "Category Hub"
    } elseif ($relPath -match '^(ar/)?guides/index\.html$') {
        $category = "guides"
        $pageType = "Guides Hub"
    } elseif ($relPath -match '^(ar/)?([^/]+)/index\.html$') {
        $category = $matches[2]
        $pageType = "Category Hub"
    } elseif ($relPath -match '^(ar/)?([^/]+)/([^/]+)/index\.html$') {
        $category = $matches[2]
        $pageType = "Calculator Subpage"
    }

    # 4. Search for breadcrumb container in HTML
    $hasBreadcrumb = $false
    $rawBreadcrumb = ""
    $containerClass = ""

    $bcRegex = '(?si)(<(nav|div)[^>]*class=["\x27]([^"\x27]*(?:breadcrumb|breadcrumbs)[^"\x27]*)["\x27][^>]*>.*?</\2>)'
    if ($content -match $bcRegex) {
        $hasBreadcrumb = $true
        $rawBreadcrumb = $matches[1]
        $containerClass = $matches[3]
    }

    # Extract items inside breadcrumb
    $items = @()
    if ($hasBreadcrumb) {
        # Find <a> tags
        $linkMatches = [regex]::Matches($rawBreadcrumb, '(?si)<a\s+[^>]*href=["\x27]([^"\x27]*)["\x27][^>]*>(.*?)</a>')
        foreach ($lm in $linkMatches) {
            $href = $lm.Groups[1].Value
            $inner = $lm.Groups[2].Value -replace '<[^>]+>', ' ' -replace '&amp;', '&' -replace '\s+', ' '
            $items += [PSCustomObject]@{ Type = "link"; Href = $href; Text = $inner.Trim() }
        }
        # Find current crumb or final span
        if ($rawBreadcrumb -match '(?si)<span[^>]*class=["\x27][^"\x27]*current[^"\x27]*["\x27][^>]*>(.*?)</span>') {
            $cur = $matches[1] -replace '<[^>]+>', ' ' -replace '&amp;', '&' -replace '\s+', ' '
            $items += [PSCustomObject]@{ Type = "current"; Href = $null; Text = $cur.Trim() }
        } elseif ($rawBreadcrumb -match '(?si)<span[^>]*style=["\x27][^"\x27]*font-weight:\s*600[^"\x27]*["\x27][^>]*>(.*?)</span>') {
            $cur = $matches[1] -replace '<[^>]+>', ' ' -replace '&amp;', '&' -replace '\s+', ' '
            $items += [PSCustomObject]@{ Type = "current"; Href = $null; Text = $cur.Trim() }
        } elseif ($rawBreadcrumb -match '(?si)<span[^>]*>([^<]+)</span>\s*</div>') {
            $cur = $matches[1] -replace '&amp;', '&' -replace '\s+', ' '
            $items += [PSCustomObject]@{ Type = "current"; Href = $null; Text = $cur.Trim() }
        }
    }

    $results += [PSCustomObject]@{
        RelPath = $relPath
        Canonical = $canonical
        Lang = $lang
        Category = $category
        PageType = $pageType
        HasBreadcrumb = $hasBreadcrumb
        ContainerClass = $containerClass
        RawBreadcrumb = $rawBreadcrumb
        ItemCount = $items.Count
        Items = $items
        IsRootHome = $isRootHome
    }
}

Write-Output "Audit extraction completed for $($results.Count) files."
$results | Export-Clixml "scratch/breadcrumb_audit_raw.xml"
