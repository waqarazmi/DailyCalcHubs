$prodUrl = "https://dailycalchubs.com/mobile-nav.js"
Write-Output "Polling live production URL: $prodUrl"

$maxAttempts = 30
$found = $false

for ($i = 1; $i -le $maxAttempts; $i++) {
    try {
        $cacheBusterUrl = "${prodUrl}?v=" + [System.Guid]::NewGuid().ToString("N")
        $resp = Invoke-WebRequest -Uri $cacheBusterUrl -UseBasicParsing -TimeoutSec 10
        if ($resp.Content.IndexOf("mobOverviewTitle") -lt 0) {
            Write-Output "SUCCESS: Confirmed mobOverviewTitle removed on live edge at attempt $($i)!"
            $found = $true
            break
        } else {
            Write-Output "Attempt $($i): Previous version still serving. Waiting 5s..."
        }
    } catch {
        Write-Output "Attempt $($i) error: $($_.Exception.Message). Waiting 5s..."
    }
    Start-Sleep -Seconds 5
}

if (-not $found) {
    Write-Output "Deployment verification still pending on live edge."
} else {
    Write-Output "Live deployment confirmed!"
}
