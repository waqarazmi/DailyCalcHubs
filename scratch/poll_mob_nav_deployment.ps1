$navUrl = "https://dailycalchubs.com/mobile-nav.js"
$targetPattern = "getAttribute('data-cat') === 'about'"

Write-Output "Polling live Cloudflare edge for mobile-nav.js update (commit 043086c)..."

$maxAttempts = 30
$deployed = $false

for ($i = 1; $i -le $maxAttempts; $i++) {
    $guid = [System.Guid]::NewGuid().ToString("N")
    try {
        $resp = Invoke-WebRequest -Uri "${navUrl}?v=$guid" -UseBasicParsing -TimeoutSec 10 -Headers @{ "Cache-Control" = "no-cache" }
        if ($resp.Content.Contains($targetPattern)) {
            Write-Output "SUCCESS: Detected updated mobile-nav.js on Cloudflare live edge at attempt $i!"
            $deployed = $true
            break
        } else {
            Write-Output "Attempt $i`: mobile-nav.js still old version, waiting 5 seconds..."
        }
    } catch {
        Write-Output "Attempt $i error: $($_.Exception.Message)"
    }
    Start-Sleep -Seconds 5
}

if (-not $deployed) {
    throw "Cloudflare deployment timed out after $maxAttempts attempts."
}
