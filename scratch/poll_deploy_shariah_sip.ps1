Write-Output "Polling Cloudflare Pages edge for theme.css deployment..."
$found = $false
for ($i = 1; $i -le 40; $i++) {
    Start-Sleep -Seconds 3
    $cb = Get-Random
    $res = curl.exe -s "https://dailycalchubs.com/theme.css?cb=$cb"
    if ($res -match "#tabContentGoal \.mini-chip-btn" -and $res -match "#resultsGoalWrap \.sip-result-card:not\(\.highlight\)") {
        Write-Output "SUCCESS: Cloudflare edge deployment is LIVE with commit 31fc144! (Attempt $i)"
        $found = $true
        break
    } else {
        Write-Output "Attempt $i - waiting for Cloudflare edge propagation..."
    }
}

if (-not $found) {
    Write-Error "Deployment timed out waiting for theme.css on live edge."
    exit 1
}
