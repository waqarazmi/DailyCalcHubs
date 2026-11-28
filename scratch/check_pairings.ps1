$ErrorActionPreference = "Stop"

$inv = Import-Csv -Path "$PSScriptRoot\page_inventory_raw.csv" -Encoding UTF8

$pairs = @()
$orphans = @()

foreach ($p in $inv) {
    if ($p.PageUrl -eq "/404.html") { continue }
    $target = $p.DesktopBtnHref
    $normTarget = $target
    if ($normTarget -match "^https?://dailycalchubs\.com(/.*)$") {
        $normTarget = $Matches[1]
    }
    if (-not $normTarget.EndsWith("/") -and -not ($normTarget -match "\.[a-zA-Z0-9]+$")) {
        $normTarget += "/"
    }

    $targetPage = $inv | Where-Object { $_.PageUrl -eq $normTarget }
    if ($targetPage) {
        # Check reciprocal target
        $recipTarget = $targetPage.DesktopBtnHref
        $normRecip = $recipTarget
        if ($normRecip -match "^https?://dailycalchubs\.com(/.*)$") {
            $normRecip = $Matches[1]
        }
        if (-not $normRecip.EndsWith("/") -and -not ($normRecip -match "\.[a-zA-Z0-9]+$")) {
            $normRecip += "/"
        }

        $isReciprocal = ($normRecip -eq $p.PageUrl)
        $pairs += [PSCustomObject]@{
            PageUrl = $p.PageUrl
            Lang = $p.HtmlLang
            Target = $normTarget
            TargetLang = $targetPage.HtmlLang
            IsReciprocal = $isReciprocal
            RecipTarget = $normRecip
        }
    } else {
        $orphans += $p
    }
}

Write-Output "Total Paired Pages: $($pairs.Count)"
Write-Output "Total Orphan Pages: $($orphans.Count)"

$nonReciprocal = $pairs | Where-Object { -not $_.IsReciprocal }
Write-Output "Non-Reciprocal Pairings: $($nonReciprocal.Count)"
foreach ($nr in $nonReciprocal) {
    Write-Output " - $($nr.PageUrl) ($($nr.Lang)) -> $($nr.Target) but $($nr.Target) -> $($nr.RecipTarget)"
}
