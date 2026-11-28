# Poll live production edge until bilingual about us hub is detected
$enUrl = "https://dailycalchubs.com/about/"
$arUrl = "https://dailycalchubs.com/ar/about/"

Write-Output "Polling live production URLs for bilingual About Us Hub..."

$maxAttempts = 35
$enFound = $false
$arFound = $false

for ($i = 1; $i -le $maxAttempts; $i++) {
    $guid = [System.Guid]::NewGuid().ToString("N")
    
    if (-not $enFound) {
        try {
            $cacheBusterUrl = "${enUrl}?v=$guid"
            $resp = Invoke-WebRequest -Uri $cacheBusterUrl -UseBasicParsing -TimeoutSec 10
            if ($resp.Content.IndexOf("institutional-grid") -ge 0) {
                Write-Output "SUCCESS: Detected institutional-grid on English live edge at attempt $i!"
                $enFound = $true
            } else {
                Write-Output "Attempt $i`: English old version still serving..."
            }
        } catch {
            Write-Output "Attempt $i EN error: $($_.Exception.Message)"
        }
    }

    if (-not $arFound) {
        try {
            $cacheBusterUrl = "${arUrl}?v=$guid"
            $resp = Invoke-WebRequest -Uri $cacheBusterUrl -UseBasicParsing -TimeoutSec 10
            if ($resp.Content.IndexOf("institutional-grid") -ge 0) {
                Write-Output "SUCCESS: Detected institutional-grid on Arabic live edge at attempt $i!"
                $arFound = $true
            } else {
                Write-Output "Attempt $i`: Arabic old version still serving..."
            }
        } catch {
            Write-Output "Attempt $i AR error: $($_.Exception.Message)"
        }
    }

    if ($enFound -and $arFound) {
        break
    }

    Start-Sleep -Seconds 6
}

if (-not ($enFound -and $arFound)) {
    Write-Error "Deployment verification timed out after $maxAttempts attempts."
    exit 1
}

Write-Output "SUCCESS: Both English and Arabic hubs are live on Cloudflare Pages!"
