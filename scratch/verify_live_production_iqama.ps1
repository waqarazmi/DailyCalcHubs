param([int]$CdpPort = 9895)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"

# 1. Poll Cloudflare Edge for theme.css deployment
Write-Host "Polling Cloudflare Global Edge for theme.css update containing .calc-status-badge..."
$deployed = $false
$maxAttempts = 30
$attempt = 0

while (-not $deployed -and $attempt -lt $maxAttempts) {
    $attempt++
    $cacheBuster = [System.Guid]::NewGuid().ToString("N")
    $url = "https://dailycalchubs.com/theme.css?cb=$cacheBuster"
    try {
        $resp = Invoke-WebRequest -Uri $url -Headers @{ "Cache-Control" = "no-cache, no-store, must-revalidate"; "Pragma" = "no-cache" } -UseBasicParsing -TimeoutSec 10
        if ($resp.Content -match "\.calc-status-badge") {
            Write-Host "SUCCESS: Cloudflare edge deployed at attempt $($attempt)!"
            $deployed = $true
            break
        } else {
            Write-Host "Attempt $($attempt): Not yet detected on edge, waiting 6 seconds..."
        }
    } catch {
        Write-Host "Attempt $($attempt): Request error ($($_.Exception.Message)), retrying..."
    }
    Start-Sleep -Seconds 6
}

if (-not $deployed) {
    Write-Error "Deployment timeout after $maxAttempts attempts. Edge has not updated yet."
}

# 2. Launch headless Chrome to verify live production
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_live_iqama_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$chromeProcess = Start-Process -FilePath $chromePath -ArgumentList @(
    "--remote-debugging-port=$CdpPort",
    "--user-data-dir=$tempProfile",
    "--no-first-run",
    "--no-default-browser-check",
    "--disable-background-networking",
    "--headless=new"
) -PassThru

Start-Sleep -Seconds 2

try {
    $targetsJson = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json"
    $pageTarget = $targetsJson | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    $wsUri = [System.Uri]::new($pageTarget.webSocketDebuggerUrl)
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync($wsUri, [System.Threading.CancellationToken]::None).Wait()

    $cmdId = 600
    function Send-Cmd($method, $params = @{}) {
        $script:cmdId++
        $id = $script:cmdId
        $msg = @{ id = $id; method = $method; params = $params } | ConvertTo-Json -Compress
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($msg)
        $ws.SendAsync([System.ArraySegment[byte]]::new($bytes), [System.Net.WebSockets.WebSocketMessageType]::Text, $true, [System.Threading.CancellationToken]::None).Wait()
        $buf = New-Object byte[] 4194304
        while ($true) {
            $ms = New-Object System.IO.MemoryStream
            do {
                $seg = [System.ArraySegment[byte]]::new($buf)
                $res = $ws.ReceiveAsync($seg, [System.Threading.CancellationToken]::None).Result
                $ms.Write($buf, 0, $res.Count)
            } while (-not $res.EndOfMessage)
            $p = [System.Text.Encoding]::UTF8.GetString($ms.ToArray()) | ConvertFrom-Json
            if ($p.id -eq $id) { return $p }
        }
    }

    [void](Send-Cmd "Page.enable")
    [void](Send-Cmd "DOM.enable")
    [void](Send-Cmd "CSS.enable")
    [void](Send-Cmd "Runtime.enable")

    function Exec-Js($script) {
        $res = Send-Cmd "Runtime.evaluate" @{
            expression = $script
            returnByValue = $true
            awaitPromise = $true
        }
        if ($res.result.result.value) { return $res.result.result.value }
        if ($res.result.value) { return $res.result.value }
        return $res
    }

    $prodResults = @{}
    $prodResults["deployment_attempt"] = $attempt
    $prodResults["commit"] = "943b245"

    $liveUrl = "https://dailycalchubs.com/ar/saudi-iqama-calculator/?cb=" + [System.Guid]::NewGuid().ToString("N")
    Write-Host "Navigating to live production: $liveUrl"
    [void](Send-Cmd "Page.navigate" @{ url = $liveUrl })
    Start-Sleep -Seconds 3

    $badgeExtractScript = @'
(() => {
    function parseRgb(colorStr) {
        if (!colorStr) return [0, 0, 0];
        const match = colorStr.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)/);
        if (match) return [parseInt(match[1]), parseInt(match[2]), parseInt(match[3])];
        return [0, 0, 0];
    }
    function luminance(rgb) {
        const a = rgb.map(v => {
            v /= 255;
            return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        });
        return a[0] * 0.2126 + a[1] * 0.7152 + a[2] * 0.0722;
    }
    function contrastRatio(rgb1, rgb2) {
        const lum1 = luminance(rgb1);
        const lum2 = luminance(rgb2);
        return (Math.max(lum1, lum2) + 0.05) / (Math.min(lum1, lum2) + 0.05);
    }
    const badge = document.querySelector('.calc-status-badge');
    if (!badge) return { error: 'badge not found' };
    const icon = badge.querySelector('i');
    const cs = window.getComputedStyle(badge);
    const iconCs = icon ? window.getComputedStyle(icon) : null;
    const textRgb = parseRgb(cs.color);
    const bgRgb = parseRgb(cs.backgroundColor);
    const cr = parseFloat(contrastRatio(textRgb, bgRgb).toFixed(2));
    const parentCard = badge.closest('.calc-card');
    const parentCs = parentCard ? window.getComputedStyle(parentCard) : null;

    return {
        text: badge.innerText.trim(),
        hasCheckIcon: !!(icon && icon.classList.contains('fa-check-circle')),
        color: cs.color,
        backgroundColor: cs.backgroundColor,
        borderColor: cs.borderColor,
        borderWidth: cs.borderWidth,
        borderRadius: cs.borderRadius,
        padding: cs.padding,
        fontSize: cs.fontSize,
        fontWeight: cs.fontWeight,
        iconColor: iconCs ? iconCs.color : null,
        contrast: cr,
        passAa: cr >= 4.5,
        parentBackground: parentCs ? parentCs.backgroundColor : null
    };
})()
'@

    # 1. Live Dark Mode Desktop (1280x800)
    Exec-Js "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
    [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 1280; height = 800; deviceScaleFactor = 1; mobile = $false })
    Start-Sleep -Milliseconds 400
    Exec-Js "document.querySelector('.calc-status-badge').scrollIntoView({block: 'center'});" | Out-Null
    Start-Sleep -Milliseconds 400

    $liveDarkDesk = Exec-Js $badgeExtractScript
    $prodResults["live_dark_desktop"] = $liveDarkDesk

    $clipDarkDesk = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "live_prod_iqama_badge_dark_desktop.png"), [System.Convert]::FromBase64String($clipDarkDesk.result.data))
    Write-Host "Saved live_prod_iqama_badge_dark_desktop.png"

    # 2. Live Dark Mode Mobile (390x844)
    [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 390; height = 844; deviceScaleFactor = 2; mobile = $true })
    Start-Sleep -Milliseconds 400
    Exec-Js "document.querySelector('.calc-status-badge').scrollIntoView({block: 'center'});" | Out-Null
    Start-Sleep -Milliseconds 400

    $liveDarkMob = Exec-Js $badgeExtractScript
    $prodResults["live_dark_mobile"] = $liveDarkMob

    $clipDarkMob = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "live_prod_iqama_badge_dark_mobile.png"), [System.Convert]::FromBase64String($clipDarkMob.result.data))
    Write-Host "Saved live_prod_iqama_badge_dark_mobile.png"

    # 3. Live Light Mode Desktop (Preservation check)
    Exec-Js "document.documentElement.removeAttribute('data-theme'); document.documentElement.setAttribute('data-theme', 'light');" | Out-Null
    [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 1280; height = 800; deviceScaleFactor = 1; mobile = $false })
    Start-Sleep -Milliseconds 400
    Exec-Js "document.querySelector('.calc-status-badge').scrollIntoView({block: 'center'});" | Out-Null
    Start-Sleep -Milliseconds 400

    $liveLightDesk = Exec-Js $badgeExtractScript
    $prodResults["live_light_desktop"] = $liveLightDesk

    $clipLightDesk = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "live_prod_iqama_badge_light_desktop.png"), [System.Convert]::FromBase64String($clipLightDesk.result.data))
    Write-Host "Saved live_prod_iqama_badge_light_desktop.png"

    # 4. Live Light Mode Mobile (Preservation check)
    [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 390; height = 844; deviceScaleFactor = 2; mobile = $true })
    Start-Sleep -Milliseconds 400
    Exec-Js "document.querySelector('.calc-status-badge').scrollIntoView({block: 'center'});" | Out-Null
    Start-Sleep -Milliseconds 400

    $liveLightMob = Exec-Js $badgeExtractScript
    $prodResults["live_light_mobile"] = $liveLightMob

    $clipLightMob = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "live_prod_iqama_badge_light_mobile.png"), [System.Convert]::FromBase64String($clipLightMob.result.data))
    Write-Host "Saved live_prod_iqama_badge_light_mobile.png"

    # Save complete live results
    $prodJsonPath = Join-Path $artifactDir "live_production_iqama_badge_results.json"
    $prodResults | ConvertTo-Json -Depth 6 | Set-Content -Path $prodJsonPath -Encoding UTF8
    Write-Host "Live production verification complete. Saved to $prodJsonPath"

} finally {
    try {
        if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
            $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait(2000)
        }
    } catch {}
    if ($chromeProcess -and -not $chromeProcess.HasExited) { $chromeProcess.Kill() }
    if (Test-Path $tempProfile) { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue }
}
