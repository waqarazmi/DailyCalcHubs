$iqamaUrl = "https://dailycalchubs.com/saudi-iqama-calculator/"
$contactUrl = "https://dailycalchubs.com/contact/"
$arIqamaUrl = "https://dailycalchubs.com/ar/saudi-iqama-calculator/"
$arContactUrl = "https://dailycalchubs.com/ar/contact/"

$arAboutText = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646\u0020\u0646\u062d\u0646")

Write-Output "Polling live Cloudflare edge for release commit bef99e4..."

$maxAttempts = 40
$iqamaOk = $false
$contactOk = $false
$arIqamaOk = $false
$arContactOk = $false

for ($i = 1; $i -le $maxAttempts; $i++) {
    $guid = [System.Guid]::NewGuid().ToString("N")

    if (-not $iqamaOk) {
        try {
            $resp = Invoke-WebRequest -Uri "${iqamaUrl}?v=$guid" -UseBasicParsing -TimeoutSec 10
            if ($resp.Content.IndexOf('Saudi Iqama Calculator</span>') -ge 0 -and $resp.Content.IndexOf('class="breadcrumbs-bar"') -ge 0) {
                Write-Output "SUCCESS: Detected breadcrumbs-bar in saudi-iqama-calculator/ on live edge at attempt $i!"
                $iqamaOk = $true
            } else {
                Write-Output "Attempt $i`: saudi-iqama-calculator/ waiting for deployment..."
            }
        } catch {
            Write-Output "Attempt $i iqama error: $($_.Exception.Message)"
        }
    }

    if (-not $contactOk) {
        try {
            $resp = Invoke-WebRequest -Uri "${contactUrl}?v=$guid" -UseBasicParsing -TimeoutSec 10
            if ($resp.Content.IndexOf('href="/about/">About Us</a>') -ge 0) {
                Write-Output "SUCCESS: Detected /about/ link in contact/ on live edge at attempt $i!"
                $contactOk = $true
            } else {
                Write-Output "Attempt $i`: contact/ waiting for deployment..."
            }
        } catch {
            Write-Output "Attempt $i contact error: $($_.Exception.Message)"
        }
    }

    if (-not $arIqamaOk) {
        try {
            $resp = Invoke-WebRequest -Uri "${arIqamaUrl}?v=$guid" -UseBasicParsing -TimeoutSec 10
            if ($resp.Content.IndexOf('class="breadcrumbs-bar"') -ge 0) {
                Write-Output "SUCCESS: Detected breadcrumbs-bar in ar/saudi-iqama-calculator/ on live edge at attempt $i!"
                $arIqamaOk = $true
            } else {
                Write-Output "Attempt $i`: ar/saudi-iqama-calculator/ waiting for deployment..."
            }
        } catch {
            Write-Output "Attempt $i arIqama error: $($_.Exception.Message)"
        }
    }

    if (-not $arContactOk) {
        try {
            $resp = Invoke-WebRequest -Uri "${arContactUrl}?v=$guid" -UseBasicParsing -TimeoutSec 10
            if ($resp.Content.IndexOf('href="/ar/about/"') -ge 0) {
                Write-Output "SUCCESS: Detected /ar/about/ link in ar/contact/ on live edge at attempt $i!"
                $arContactOk = $true
            } else {
                Write-Output "Attempt $i`: ar/contact/ waiting for deployment..."
            }
        } catch {
            Write-Output "Attempt $i arContact error: $($_.Exception.Message)"
        }
    }

    if ($iqamaOk -and $contactOk -and $arIqamaOk -and $arContactOk) {
        Write-Output "`n>>> CLOUDFLARE DEPLOYMENT CONFIRMED LIVE ON EDGE! <<<"
        break
    }

    Start-Sleep -Seconds 5
}
