param(
    [int]$maxAttempts = 30,
    [int]$delaySeconds = 6
)
$urls = @(
    "https://dailycalchubs.com/contact/",
    "https://dailycalchubs.com/ar/contact/"
)

Write-Output "Polling live production pages for scrollToConfirmation..."
for ($i = 1; $i -le $maxAttempts; $i++) {
    $allUpdated = $true
    foreach ($u in $urls) {
        try {
            $ticks = [System.DateTime]::UtcNow.Ticks
            $fullUrl = "$u`?v=$ticks"
            $resp = Invoke-WebRequest -Uri $fullUrl -UseBasicParsing
            if ($resp.Content -notmatch "scrollToConfirmation") {
                $allUpdated = $false
                Write-Output "[$i/$maxAttempts] Still waiting for $u..."
                break
            } else {
                Write-Output "[$i/$maxAttempts] Verified $u contains scrollToConfirmation"
            }
        } catch {
            $allUpdated = $false
            Write-Output "[$i/$maxAttempts] Request error: $_"
            break
        }
    }

    if ($allUpdated) {
        Write-Output "SUCCESS: Live production deployment contains scrollToConfirmation on both EN and AR!"
        exit 0
    }

    Start-Sleep -Seconds $delaySeconds
}

Write-Error "Timed out waiting for production deployment to propagate."
exit 1
