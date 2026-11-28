$ErrorActionPreference = "Stop"

$inv = Import-Csv -Path "$PSScriptRoot\page_inventory_raw.csv" -Encoding UTF8

Write-Output "Total Pages: $($inv.Count)"

$enPages = $inv | Where-Object { $_.HtmlLang -eq "en" }
$arPages = $inv | Where-Object { $_.HtmlLang -eq "ar" }

Write-Output "English Pages: $($enPages.Count)"
Write-Output "Arabic Pages: $($arPages.Count)"

# 1. Missing button
$missingBtn = $inv | Where-Object { [string]::IsNullOrWhiteSpace($_.DesktopBtnHref) }
Write-Output "`nPages Missing Desktop Lang Button: $($missingBtn.Count)"
foreach ($m in $missingBtn) {
    Write-Output " - $($m.PageUrl)"
}

# 2. Desktop vs Mobile Mismatch
$mismatchBtn = $inv | Where-Object { -not [string]::IsNullOrWhiteSpace($_.DesktopBtnHref) -and $_.DesktopBtnHref -ne $_.MobileBtnHref }
Write-Output "`nDesktop vs Mobile Button Mismatches: $($mismatchBtn.Count)"
foreach ($m in $mismatchBtn) {
    Write-Output " - $($m.PageUrl): Desktop='$($m.DesktopBtnHref)' vs Mobile='$($m.MobileBtnHref)'"
}

# 3. Check Language Toggle Target Existence
$allUrls = $inv | ForEach-Object { $_.PageUrl }
$brokenTargets = @()
$hubRedirectsOnChildPages = @()

foreach ($p in $inv) {
    if ([string]::IsNullOrWhiteSpace($p.DesktopBtnHref)) { continue }
    $target = $p.DesktopBtnHref

    # Normalize target URL
    $normTarget = $target
    if ($normTarget -match "^https?://dailycalchubs\.com(/.*)$") {
        $normTarget = $Matches[1]
    }
    if (-not $normTarget.EndsWith("/") -and -not ($normTarget -match "\.[a-zA-Z0-9]+$")) {
        $normTarget += "/"
    }

    # Check existence
    $exists = $allUrls -contains $normTarget
    if (-not $exists) {
        $brokenTargets += [PSCustomObject]@{
            PageUrl = $p.PageUrl
            Lang = $p.HtmlLang
            Target = $target
            NormTarget = $normTarget
        }
    }

    # Check if a child tool page points to a Hub page
    # Hub pages: /, /ar/, /saudi-iqama-calculator/, /ar/saudi-iqama-calculator/, etc.
    $hubUrls = @(
        "/", "/ar/",
        "/saudi-iqama-calculator/", "/ar/saudi-iqama-calculator/",
        "/saudi-remittance-calculator/", "/ar/saudi-remittance-calculator/",
        "/saudi-salary-calculator/", "/ar/saudi-salary-calculator/",
        "/everyday-smart-calculator/", "/ar/everyday-smart-calculator/",
        "/shariah-sip-calculator/", "/ar/shariah-sip-calculator/",
        "/travel-booking-calculator/", "/ar/travel-booking-calculator/",
        "/about/", "/ar/about/",
        "/prayer-times/", "/ar/prayer-times/"
    )

    $isHubPage = $hubUrls -contains $p.PageUrl
    $targetIsHub = $hubUrls -contains $normTarget

    if (-not $isHubPage -and $targetIsHub) {
        $hubRedirectsOnChildPages += [PSCustomObject]@{
            PageUrl = $p.PageUrl
            Lang = $p.HtmlLang
            Target = $target
            NormTarget = $normTarget
        }
    }
}

Write-Output "`nBroken / Non-Existent Target URLs: $($brokenTargets.Count)"
foreach ($b in $brokenTargets) {
    Write-Output " - $($b.PageUrl) ($($b.Lang)) -> $($b.Target) (Norm: $($b.NormTarget))"
}

Write-Output "`nChild Pages that point to a Category HUB / Homepage: $($hubRedirectsOnChildPages.Count)"
foreach ($h in $hubRedirectsOnChildPages) {
    Write-Output " - $($h.PageUrl) ($($h.Lang)) -> $($h.Target)"
}
