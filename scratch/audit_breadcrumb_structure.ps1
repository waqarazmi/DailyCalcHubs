$raw = Import-Clixml "scratch/breadcrumb_audit_raw.xml"
$nonHome = $raw | Where-Object { -not $_.IsRootHome }

$auditDetails = @()

foreach ($page in $nonHome) {
    $rel = $page.RelPath
    $lang = $page.Lang
    $pageType = $page.PageType
    $cat = $page.Category
    $hasBc = $page.HasBreadcrumb
    $items = $page.Items
    $itemCount = $page.ItemCount

    $status = "PASS"
    $issues = @()

    if (-not $hasBc) {
        $status = "MISSING"
        $issues += "Breadcrumb row is completely missing from HTML."
    } else {
        # Check Item 1: Home link
        if ($itemCount -lt 1 -or $items[0].Type -ne "link") {
            $status = "INCORRECT"
            $issues += "First breadcrumb item is not a link."
        } else {
            $homeHref = $items[0].Href
            $homeText = $items[0].Text
            if ($lang -eq "en") {
                if ($homeHref -ne "/" -and $homeHref -ne "/index.html") {
                    $status = "INCORRECT"
                    $issues += "Home link href is '$homeHref' (expected '/')."
                }
                if ($homeText -notmatch 'Home') {
                    $status = "INCORRECT"
                    $issues += "Home link text is '$homeText' (expected 'Home')."
                }
            } else {
                # Arabic Home
                if ($homeHref -ne "/ar/" -and $homeHref -ne "/ar" -and $homeHref -ne "/ar/index.html") {
                    $status = "INCORRECT"
                    $issues += "Arabic Home link href is '$homeHref' (expected '/ar/')."
                }
                $arHomeRegex = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629")
                if ($homeText -notmatch $arHomeRegex) {
                    $status = "INCORRECT"
                    $issues += "Arabic Home link text does not match Arabic Home pattern."
                }
            }
        }

        # Check Category Hub & About Us Hub: Expected 2 items
        if ($pageType -eq "Category Hub" -or $pageType -eq "About Us Hub" -or $pageType -eq "Guides Hub") {
            if ($itemCount -lt 2) {
                $status = "INCOMPLETE"
                $issues += "Breadcrumb has only $itemCount item(s) (expected 2: Home / Current Hub)."
            } elseif ($itemCount -gt 2) {
                $status = "INCORRECT"
                $issues += "Breadcrumb has $itemCount items (expected 2: Home / Current Hub)."
            } else {
                # Second item should be current page (non-link)
                $hubCrumb = $items[1]
                if ($hubCrumb.Type -eq "link") {
                    $status = "INCORRECT"
                    $issues += "Current hub breadcrumb is a link to '$($hubCrumb.Href)' instead of unlinked text."
                }
            }
        }

        # Check Calculator Subpage: Expected 3 items: Home / Category Hub / Current Calculator
        if ($pageType -eq "Calculator Subpage") {
            if ($itemCount -lt 3) {
                $status = "INCOMPLETE"
                $issues += "Breadcrumb has only $itemCount item(s) (expected 3: Home / Category Hub / Current Calculator)."
            } elseif ($itemCount -gt 3) {
                $status = "INCORRECT"
                $issues += "Breadcrumb has $itemCount items (expected 3: Home / Category Hub / Current Calculator)."
            } else {
                # Item 2 should be Category Hub link
                $parentCrumb = $items[1]
                if ($parentCrumb.Type -ne "link") {
                    $status = "INCORRECT"
                    $issues += "Parent category crumb is not a link."
                } else {
                    $expectedHubPath = if ($lang -eq "ar") { "/ar/$cat/" } else { "/$cat/" }
                    $actualHref = $parentCrumb.Href
                    if ($actualHref -ne $expectedHubPath -and $actualHref -ne ($expectedHubPath.TrimEnd('/'))) {
                        $status = "INCORRECT"
                        $issues += "Parent category link href is '$actualHref' (expected '$expectedHubPath')."
                    }
                }

                # Item 3 should be current subpage (non-link)
                $curCrumb = $items[2]
                if ($curCrumb.Type -eq "link") {
                    $status = "INCORRECT"
                    $issues += "Current subpage crumb is a link to '$($curCrumb.Href)' instead of unlinked text."
                }
            }
        }

        # Check Institutional Child Page: Expected 3 items: Home / About Us / Current Institutional Page
        if ($pageType -eq "Institutional Child") {
            if ($itemCount -lt 3) {
                $status = "INCOMPLETE"
                $issues += "Breadcrumb has only $itemCount item(s) (expected 3: Home / About Us / Current Institutional Page). Intermediate About Us hub is missing!"
            } elseif ($itemCount -gt 3) {
                $status = "INCORRECT"
                $issues += "Breadcrumb has $itemCount items (expected 3: Home / About Us / Current Institutional Page)."
            } else {
                # Item 2 should be About Us link
                $parentCrumb = $items[1]
                if ($parentCrumb.Type -ne "link") {
                    $status = "INCORRECT"
                    $issues += "Parent About Us crumb is not a link."
                } else {
                    $expectedHubPath = if ($lang -eq "ar") { "/ar/about/" } else { "/about/" }
                    $actualHref = $parentCrumb.Href
                    if ($actualHref -ne $expectedHubPath -and $actualHref -ne ($expectedHubPath.TrimEnd('/'))) {
                        $status = "INCORRECT"
                        $issues += "Parent About Us link href is '$actualHref' (expected '$expectedHubPath')."
                    }
                }
            }
        }
    }

    $auditDetails += [PSCustomObject]@{
        RelPath = $rel
        Canonical = $page.Canonical
        Lang = $lang
        Category = $cat
        PageType = $pageType
        HasBreadcrumb = $hasBc
        ContainerClass = $page.ContainerClass
        ItemCount = $itemCount
        Items = $items
        Status = $status
        Issues = $issues
    }
}

Write-Output "=== DETAILED AUDIT RESULTS SUMMARY ==="
$passCount = ($auditDetails | Where-Object { $_.Status -eq "PASS" }).Count
$missingCount = ($auditDetails | Where-Object { $_.Status -eq "MISSING" }).Count
$incompleteCount = ($auditDetails | Where-Object { $_.Status -eq "INCOMPLETE" }).Count
$incorrectCount = ($auditDetails | Where-Object { $_.Status -eq "INCORRECT" }).Count

Write-Output "Total Pages Audited: $($auditDetails.Count)"
Write-Output "  PASS: $passCount"
Write-Output "  MISSING: $missingCount"
Write-Output "  INCOMPLETE: $incompleteCount"
Write-Output "  INCORRECT: $incorrectCount"

Write-Output "`n=== INCOMPLETE PAGES ==="
$auditDetails | Where-Object { $_.Status -eq "INCOMPLETE" } | ForEach-Object {
    Write-Output "[$($_.Lang.ToUpper())] ($($_.PageType)) $($_.RelPath) -> Items: $($_.ItemCount), Issues: $($_.Issues -join '; ')"
}

Write-Output "`n=== INCORRECT PAGES ==="
$auditDetails | Where-Object { $_.Status -eq "INCORRECT" } | ForEach-Object {
    Write-Output "[$($_.Lang.ToUpper())] ($($_.PageType)) $($_.RelPath) -> Items: $($_.ItemCount), Issues: $($_.Issues -join '; ')"
}

$auditDetails | Export-Clixml "scratch/breadcrumb_audit_details.xml"
