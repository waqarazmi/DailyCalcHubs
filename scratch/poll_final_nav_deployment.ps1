$navJsonUrl = "https://dailycalchubs.com/navigation-data.json"
$arAboutUrl = "https://dailycalchubs.com/ar/about/"
$contactUrl = "https://dailycalchubs.com/contact/"

$arContactText = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u062a\u0648\u0627\u0635\u0644\u0020\u0648\u0627\u0644\u062f\u0639\u0645")

Write-Output "Polling live Cloudflare edge for release commit 65a96a0..."

$maxAttempts = 30
$navJsonOk = $false
$arAboutOk = $false
$contactOk = $false

for ($i = 1; $i -le $maxAttempts; $i++) {
    $guid = [System.Guid]::NewGuid().ToString("N")

    if (-not $navJsonOk) {
        try {
            $resp = Invoke-WebRequest -Uri "${navJsonUrl}?v=$guid" -UseBasicParsing -TimeoutSec 10
            if ($resp.Content.IndexOf($arContactText) -ge 0) {
                Write-Output "SUCCESS: Detected '$arContactText' in navigation-data.json on edge at attempt $i!"
                $navJsonOk = $true
            } else {
                Write-Output "Attempt $i`: navigation-data.json waiting for deployment..."
            }
        } catch {
            Write-Output "Attempt $i navJson error: $($_.Exception.Message)"
        }
    }

    if (-not $arAboutOk) {
        try {
            $resp = Invoke-WebRequest -Uri "${arAboutUrl}?v=$guid" -UseBasicParsing -TimeoutSec 10
            if ($resp.Content.IndexOf($arContactText) -ge 0) {
                Write-Output "SUCCESS: Detected '$arContactText' in ar/about/ dropdown on edge at attempt $i!"
                $arAboutOk = $true
            } else {
                Write-Output "Attempt $i`: ar/about/ waiting for deployment..."
            }
        } catch {
            Write-Output "Attempt $i arAbout error: $($_.Exception.Message)"
        }
    }

    if (-not $contactOk) {
        try {
            $resp = Invoke-WebRequest -Uri "${contactUrl}?v=$guid" -UseBasicParsing -TimeoutSec 10
            if ($resp.Content.IndexOf("about-hub-link") -ge 0) {
                Write-Output "SUCCESS: Detected 'about-hub-link' in contact/ on edge at attempt $i!"
                $contactOk = $true
            } else {
                Write-Output "Attempt $i`: contact/ waiting for deployment..."
            }
        } catch {
            Write-Output "Attempt $i contact error: $($_.Exception.Message)"
        }
    }

    if ($navJsonOk -and $arAboutOk -and $contactOk) {
        break
    }

    Start-Sleep -Seconds 6
}

if (-not ($navJsonOk -and $arAboutOk -and $contactOk)) {
    Write-Error "Cloudflare deployment polling timed out after $maxAttempts attempts."
    exit 1
}

Write-Output "SUCCESS: Release commit 65a96a0 is FULLY LIVE on Cloudflare Pages edge!"
