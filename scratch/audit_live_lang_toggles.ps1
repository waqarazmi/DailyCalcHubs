$ErrorActionPreference = "Continue"

$iqamaUrls = @(
    "/saudi-iqama-calculator/",
    "/saudi-iqama-calculator/dependent-fee/",
    "/saudi-iqama-calculator/family-dependent-cost/",
    "/saudi-iqama-calculator/iqama-cost/",
    "/saudi-iqama-calculator/maktab-amal/",
    "/saudi-iqama-calculator/renewal-fee/",
    "/saudi-iqama-calculator/renewal-guide/",
    "/saudi-iqama-calculator/work-permit/",
    "/ar/saudi-iqama-calculator/",
    "/ar/saudi-iqama-calculator/dependent-fee/",
    "/ar/saudi-iqama-calculator/family-dependent-cost/",
    "/ar/saudi-iqama-calculator/iqama-cost/",
    "/ar/saudi-iqama-calculator/maktab-amal/",
    "/ar/saudi-iqama-calculator/renewal-fee/",
    "/ar/saudi-iqama-calculator/renewal-guide/",
    "/ar/saudi-iqama-calculator/work-permit/"
)

Write-Output "Auditing Live Iqama Pages on https://dailycalchubs.com ...`n"

foreach ($u in $iqamaUrls) {
    $liveUrl = "https://dailycalchubs.com" + $u
    try {
        $resp = Invoke-WebRequest -Uri $liveUrl -UseBasicParsing -TimeoutSec 10
        $content = $resp.Content

        # Find lang switch button
        $langBtnHref = ""
        if ($content -match '<a\s+[^>]*class="[^"]*lang-switch-btn[^"]*"[^>]*href="([^"]+)"') {
            $langBtnHref = $Matches[1]
        } elseif ($content -match '<a\s+[^>]*href="([^"]+)"[^>]*class="[^"]*lang-switch-btn[^"]*"') {
            $langBtnHref = $Matches[1]
        }

        # Check where that destination resolves
        $targetUrl = "https://dailycalchubs.com" + $langBtnHref
        $targetResp = Invoke-WebRequest -Uri $targetUrl -UseBasicParsing -TimeoutSec 10
        $finalTargetUrl = $targetResp.BaseResponse.ResponseUri.AbsoluteUri

        Write-Output "$u -> Button: '$langBtnHref' | Resolves to: $finalTargetUrl (Status: $($targetResp.StatusCode))"
    } catch {
        Write-Output "$u -> ERROR: $($_.Exception.Message)"
    }
}
