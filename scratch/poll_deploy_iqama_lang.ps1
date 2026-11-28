Write-Output "Polling Cloudflare Pages edge for commit 572b543 deployment..."
$found = $false
for ($i = 1; $i -le 40; $i++) {
    Start-Sleep -Seconds 3
    $cb = Get-Random
    $res = curl.exe -s "https://dailycalchubs.com/saudi-iqama-calculator/?cb=$cb"
    if ($res -match "syncIqamaLangToggleHref" -and $res -match "updateIqamaUrlDuration") {
        Write-Output "SUCCESS: Cloudflare edge deployment is LIVE with commit 572b543! (Attempt $i)"
        $found = $true
        break
    } else {
        Write-Output "Attempt $i - waiting for Cloudflare edge deployment..."
    }
}

if (-not $found) {
    Write-Error "Deployment timed out waiting for saudi-iqama-calculator on live edge."
    exit 1
}
