$raw = [System.IO.File]::ReadAllBytes('ar/about/index.html')
$text = [System.Text.Encoding]::UTF8.GetString($raw)

$emDash = [System.Text.RegularExpressions.Regex]::Unescape("\u2014")

$u_oldTitleAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0631\u0643\u0632 \u0645\u0639\u0644\u0648\u0645\u0627\u062a \u0627\u0644\u0645\u0646\u0635\u0629 \u0648\u0627\u0644\u0633\u064a\u0627\u0633\u0627\u062a \u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629 | \u0639\u0646 \u0627\u0644\u0645\u0646\u0635\u0629")
$u_newTitleAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646 \u0646\u062d\u0646 | DailyCalcHubs {0} \u0645\u062d\u0631\u0643\u0627\u062a \u0627\u0644\u062d\u0633\u0627\u0628\u0627\u062a \u0627\u0644\u0645\u0627\u0644\u064a\u0629 \u0648\u0627\u0644\u064a\u0648\u0645\u064a\u0629 \u0627\u0644\u062f\u0642\u064a\u0642\u0629" -f $emDash)

$u_oldDescAr = [System.Text.RegularExpressions.Regex]::Unescape("\u062a\u0639\u0631\u0641 \u0639\u0644\u0649 \u0645\u0646\u0635\u0629 DailyCalcHubs\u060c \u0627\u0644\u0645\u0628\u0627\u062f\u0626 \u0627\u0644\u0647\u0646\u062f\u0633\u064a\u0629\u060c \u0633\u064a\u0627\u0633\u0629 \u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629 \u0648\u0623\u0645\u0627\u0646 \u0627\u0644\u0628\u064a\u0627\u0646\u0627\u062a\u060c \u0625\u062e\u0644\u0627\u0621 \u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629 \u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629\u060c \u0634\u0631\u0648\u0637 \u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645\u060c \u0648\u0642\u0646\u0648\u0627\u062a \u0627\u0644\u062f\u0639\u0645 \u0648\u0627\u0644\u062a\u0648\u0627\u0635\u0644.")
$u_newDescAr = [System.Text.RegularExpressions.Regex]::Unescape("\u062a\u0639\u0631\u0641 \u0639\u0644\u0649 \u0645\u0646\u0635\u0629 DailyCalcHubs\u060c \u0648\u0631\u0633\u0627\u0644\u062a\u0646\u0627 \u0641\u064a \u062a\u0628\u0633\u064a\u0637 \u0627\u0644\u0642\u0631\u0627\u0631\u0627\u062a \u0627\u0644\u0645\u0627\u0644\u064a\u0629 \u0648\u0627\u0644\u0625\u062f\u0627\u0631\u064a\u0629 \u0648\u0627\u0644\u0645\u0639\u064a\u0634\u064a\u0629 \u0644\u0644\u0645\u0642\u064a\u0645\u064a\u0646 \u0648\u0627\u0644\u0645\u0648\u0627\u0637\u0646\u064a\u0646 \u0641\u064a \u0627\u0644\u0645\u0645\u0644\u0643\u0629 \u0627\u0644\u0639\u0631\u0628\u064a\u0629 \u0627\u0644\u0633\u0639\u0648\u062f\u064a\u0629 \u0648\u062f\u0648\u0644 \u0627\u0644\u062e\u0644\u064a\u062c \u0627\u0644\u0639\u0631\u0628\u064a \u0639\u0628\u0631 \u0623\u062f\u0648\u0627\u062a \u062d\u0627\u0633\u0648\u0628\u064a\u0629 \u062f\u0642\u064a\u0642\u0629 \u0648\u0633\u0631\u064a\u0639\u0629.")

$u_alManassa = [System.Text.RegularExpressions.Regex]::Unescape("\u0639\u0646 \u0627\u0644\u0645\u0646\u0635\u0629")
$u_minNahnu = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646 \u0646\u062d\u0646")
$u_hubOldBtn = [System.Text.RegularExpressions.Regex]::Unescape("\u0639\u0646 \u062f\u064a\u0644\u064a \u0643\u0627\u0644\u0643 \u0647\u0628\u0632")
$u_oldBread = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0631\u0643\u0632 \u0627\u0644\u0645\u0646\u0635\u0629 (\u0645\u0646 \u0646\u062d\u0646)")
$u_oldBadge = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u0645\u0631\u0643\u0632 \u0627\u0644\u062a\u0639\u0631\u064a\u0641\u064a \u0648\u0627\u0644\u062d\u0648\u0643\u0645\u0629 \u0627\u0644\u0645\u0624\u0633\u0633\u064a\u0629")
$u_newBadge = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646\u0635\u0629 \u0627\u0644\u062d\u0648\u0633\u0628\u0629 \u0627\u0644\u064a\u0648\u0645\u064a\u0629 \u0627\u0644\u0634\u0641\u0627\u0641\u0629")
$u_oldHeading = [System.Text.RegularExpressions.Regex]::Unescape("\u0639\u0646 \u0645\u0646\u0635\u0629 \u062f\u064a\u0644\u064a \u0643\u0627\u0644\u0643 \u0647\u0628\u0632")

$items = @(
    @{ name = "TitleTag"; str = ('<title>{0} {1} DailyCalcHubs</title>' -f $u_oldTitleAr, $emDash) },
    @{ name = "MetaDescTag"; str = ('<meta name="description" content="{0}">' -f $u_oldDescAr) },
    @{ name = "OgTitleTag"; str = ('<meta property="og:title" content="{0} {1} DailyCalcHubs">' -f $u_oldTitleAr, $emDash) },
    @{ name = "OgDescTag"; str = ('<meta property="og:description" content="{0}">' -f $u_oldDescAr) },
    @{ name = "TwTitleTag"; str = ('<meta name="twitter:title" content="{0} {1} DailyCalcHubs">' -f $u_oldTitleAr, $emDash) },
    @{ name = "TwDescTag"; str = ('<meta name="twitter:description" content="{0}">' -f $u_oldDescAr) },
    @{ name = "MegaTabTitle"; str = ('<span class="mega-cat-tab-title">{0}</span>' -f $u_alManassa) },
    @{ name = "MegaPanelTitle"; str = ('<div class="mega-panel-title">{0}</div>' -f $u_alManassa) },
    @{ name = "MegaPanelBtn"; str = ('<span>{0}</span>' -f $u_hubOldBtn) },
    @{ name = "MobileAccTitle"; str = ('<span class="mobile-acc-title">{0}</span>' -f $u_alManassa) },
    @{ name = "Breadcrumb"; str = ('<span>{0}</span>' -f $u_oldBread) },
    @{ name = "Badge"; str = ('<div class="badge-pill"><i class="fas fa-building"></i> {0}</div>' -f $u_oldBadge) },
    @{ name = "Heading"; str = ('<h1>{0}</h1>' -f $u_oldHeading) }
)

foreach ($item in $items) {
    Write-Output ("{0}: {1}" -f $item.name, $text.Contains($item.str))
}
