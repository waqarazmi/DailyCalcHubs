$ErrorActionPreference = "Stop"

$inv = Import-Csv -Path "$PSScriptRoot\page_inventory_raw.csv" -Encoding UTF8

$enPages = $inv | Where-Object { $_.HtmlLang -eq "en" -and $_.PageUrl -ne "/404.html" }

$results = @()

foreach ($en in $enPages) {
    # Expected Arabic URL
    $expectedAr = "/ar" + $en.PageUrl
    if ($en.PageUrl -eq "/") { $expectedAr = "/ar/" }

    $actualArBtn = $en.DesktopBtnHref
    $normArBtn = $actualArBtn
    if ($normArBtn -match "^https?://dailycalchubs\.com(/.*)$") {
        $normArBtn = $Matches[1]
    }
    if (-not $normArBtn.EndsWith("/") -and -not ($normArBtn -match "\.[a-zA-Z0-9]+$")) {
        $normArBtn += "/"
    }

    # Find the Arabic page
    $arPage = $inv | Where-Object { $_.PageUrl -eq $normArBtn }
    $actualEnBtn = if ($arPage) { $arPage.DesktopBtnHref } else { "PAGE_NOT_FOUND" }
    $normEnBtn = $actualEnBtn
    if ($normEnBtn -match "^https?://dailycalchubs\.com(/.*)$") {
        $normEnBtn = $Matches[1]
    }
    if (-not $normEnBtn.EndsWith("/") -and -not ($normEnBtn -match "\.[a-zA-Z0-9]+$")) {
        $normEnBtn += "/"
    }

    # Categorize
    $cat = "other"
    if ($en.PageUrl -like "*/saudi-iqama-calculator/*" -or $en.PageUrl -eq "/saudi-iqama-calculator/") { $cat = "iqama" }
    elseif ($en.PageUrl -like "*/saudi-remittance-calculator/*" -or $en.PageUrl -eq "/saudi-remittance-calculator/" -or $en.PageUrl -like "*/guides/*") { $cat = "remittance" }
    elseif ($en.PageUrl -like "*/saudi-salary-calculator/*" -or $en.PageUrl -eq "/saudi-salary-calculator/") { $cat = "salary" }
    elseif ($en.PageUrl -like "*/everyday-smart-calculator/*" -or $en.PageUrl -eq "/everyday-smart-calculator/") { $cat = "everyday" }
    elseif ($en.PageUrl -like "*/shariah-sip-calculator/*" -or $en.PageUrl -eq "/shariah-sip-calculator/") { $cat = "sip" }
    elseif ($en.PageUrl -like "*/travel-booking-calculator/*" -or $en.PageUrl -eq "/travel-booking-calculator/") { $cat = "travel" }
    elseif ($en.PageUrl -like "*/prayer-times/*" -or $en.PageUrl -eq "/prayer-times/") { $cat = "prayer" }
    elseif ($en.PageUrl -like "*/about/*" -or $en.PageUrl -like "*/contact/*" -or $en.PageUrl -like "*/privacy-policy/*" -or $en.PageUrl -like "*/disclaimer/*" -or $en.PageUrl -like "*/terms/*") { $cat = "about/legal" }
    elseif ($en.PageUrl -eq "/") { $cat = "home" }

    # Is it equivalent child tool?
    # Check if target is a hub while EN is not a hub
    $isEnHub = ($en.PageUrl -in @("/", "/saudi-iqama-calculator/", "/saudi-remittance-calculator/", "/saudi-salary-calculator/", "/everyday-smart-calculator/", "/shariah-sip-calculator/", "/travel-booking-calculator/", "/prayer-times/", "/about/"))
    $isArTargetHub = ($normArBtn -in @("/ar/", "/ar/saudi-iqama-calculator/", "/ar/saudi-remittance-calculator/", "/ar/saudi-salary-calculator/", "/ar/everyday-smart-calculator/", "/ar/shariah-sip-calculator/", "/ar/travel-booking-calculator/", "/ar/prayer-times/", "/ar/about/"))

    $enToArStatus = "PASS"
    if (-not $isEnHub -and $isArTargetHub) {
        $enToArStatus = "FAIL (Redirects to Hub)"
    } elseif (-not $arPage) {
        $enToArStatus = "FAIL (Target Not Found)"
    }

    $arToEnStatus = "PASS"
    if ($arPage) {
        $isArHub = ($arPage.PageUrl -in @("/ar/", "/ar/saudi-iqama-calculator/", "/ar/saudi-remittance-calculator/", "/ar/saudi-salary-calculator/", "/ar/everyday-smart-calculator/", "/ar/shariah-sip-calculator/", "/ar/travel-booking-calculator/", "/ar/prayer-times/", "/ar/about/"))
        $isEnTargetHub = ($normEnBtn -in @("/", "/saudi-iqama-calculator/", "/saudi-remittance-calculator/", "/saudi-salary-calculator/", "/everyday-smart-calculator/", "/shariah-sip-calculator/", "/travel-booking-calculator/", "/prayer-times/", "/about/"))
        if (-not $isArHub -and $isEnTargetHub) {
            $arToEnStatus = "FAIL (Redirects to Hub)"
        } elseif ($normEnBtn -ne $en.PageUrl) {
            $arToEnStatus = "FAIL (Mismatch: $normEnBtn)"
        }
    } else {
        $arToEnStatus = "FAIL (No Ar Page)"
    }

    $classification = if ($enToArStatus -eq "PASS" -and $arToEnStatus -eq "PASS") { "PASS" } else { "FAIL" }

    $results += [PSCustomObject]@{
        Category = $cat
        EnUrl = $en.PageUrl
        ArUrl = $normArBtn
        EnTitle = $en.Title
        ArTitle = if ($arPage) { $arPage.Title } else { "N/A" }
        EnToArResult = $enToArStatus
        ArToEnResult = $arToEnStatus
        Classification = $classification
    }
}

$results | Export-Csv -Path "$PSScriptRoot\language_switch_audit_matrix.csv" -NoTypeInformation -Encoding UTF8
Write-Output "Audited $($results.Count) Bilingual Route Pairs."
$fails = $results | Where-Object { $_.Classification -ne "PASS" }
Write-Output "Total Failures: $($fails.Count)"
foreach ($f in $fails) {
    Write-Output " - [$($f.Category)] $($f.EnUrl) <-> $($f.ArUrl) | EN->AR: $($f.EnToArResult) | AR->EN: $($f.ArToEnResult)"
}
