$enUrl = "https://dailycalchubs.com/contact/"
$arUrl = "https://dailycalchubs.com/ar/contact/"

$maxAttempts = 30
$delay = 5

for ($i = 1; $i -le $maxAttempts; $i++) {
    Write-Output "Checking deployment propagation (Attempt $i of $maxAttempts)..."
    try {
        $enHtml = (Invoke-WebRequest -Uri "$enUrl?v=$([Guid]::NewGuid().ToString('N'))" -UseBasicParsing -Headers @{ "Cache-Control" = "no-cache" }).Content
        $arHtml = (Invoke-WebRequest -Uri "$arUrl?v=$([Guid]::NewGuid().ToString('N'))" -UseBasicParsing -Headers @{ "Cache-Control" = "no-cache" }).Content

        $hasEnFix = $enHtml.Contains("fallbackResponse +=")
        $hasArFix = $arHtml.Contains("fallbackResponse +=")

        Write-Output "EN Fix Propagated: $hasEnFix | AR Fix Propagated: $hasArFix"

        if ($hasEnFix -and $hasArFix) {
            Write-Output "DEPLOYMENT_CONFIRMED_LIVE"
            exit 0
        }
    } catch {
        Write-Output "Fetch error: $_"
    }
    Start-Sleep -Seconds $delay
}

Write-Error "Deployment timed out waiting for propagation."
exit 1
