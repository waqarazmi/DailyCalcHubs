$themeUrl = "https://dailycalchubs.com/theme.css"
$targetPattern = "html[data-theme=""dark""] .nav-dropdown-item:focus-within .nav-dropdown-btn"

Write-Output "Polling live Cloudflare edge for theme.css update (commit 073a1a3)..."

$maxAttempts = 30
$deployed = $false

for ($i = 1; $i -le $maxAttempts; $i++) {
    $guid = [System.Guid]::NewGuid().ToString("N")
    try {
        $resp = Invoke-WebRequest -Uri "${themeUrl}?v=$guid" -UseBasicParsing -TimeoutSec 10 -Headers @{ "Cache-Control" = "no-cache" }
        if ($resp.Content.Contains($targetPattern)) {
            Write-Output "SUCCESS: Detected updated theme.css on Cloudflare live edge at attempt $i!"
            $deployed = $true
            break
        } else {
            Write-Output "Attempt $i`: theme.css still old version, waiting 5 seconds..."
        }
    } catch {
        Write-Output "Attempt $i error: $($_.Exception.Message)"
    }
    Start-Sleep -Seconds 5
}

if (-not $deployed) {
    throw "Cloudflare deployment timed out after $maxAttempts attempts."
}
