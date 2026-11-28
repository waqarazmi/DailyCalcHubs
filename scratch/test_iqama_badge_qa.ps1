param([int]$HttpPort = 8089, [int]$CdpPort = 9894)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"

# Stop existing processes
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

# Start local HTTP server
$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_iqama_qa_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 500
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

    $qaMetrics = @{}

    # 1. Navigate to Arabic Saudi Iqama Calculator
    Write-Host "Navigating to Arabic Saudi Iqama Calculator..."
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/ar/saudi-iqama-calculator/" })
    Start-Sleep -Seconds 2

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

    # Test 1A: Night Mode Desktop (1280x800)
    Exec-Js "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
    [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 1280; height = 800; deviceScaleFactor = 1; mobile = $false })
    Start-Sleep -Milliseconds 400
    Exec-Js "document.querySelector('.calc-status-badge').scrollIntoView({block: 'center'});" | Out-Null
    Start-Sleep -Milliseconds 300

    $darkDesk = Exec-Js $badgeExtractScript
    $qaMetrics["dark_desktop"] = $darkDesk

    $clipDarkDesk = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_iqama_badge_ar_dark_desktop.png"), [System.Convert]::FromBase64String($clipDarkDesk.result.data))
    Write-Host "Saved qa_iqama_badge_ar_dark_desktop.png"

    # Test 1B: Night Mode Mobile (390x844)
    [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 390; height = 844; deviceScaleFactor = 2; mobile = $true })
    Start-Sleep -Milliseconds 400
    Exec-Js "document.querySelector('.calc-status-badge').scrollIntoView({block: 'center'});" | Out-Null
    Start-Sleep -Milliseconds 300

    $darkMob = Exec-Js $badgeExtractScript
    $qaMetrics["dark_mobile"] = $darkMob

    $clipDarkMob = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_iqama_badge_ar_dark_mobile.png"), [System.Convert]::FromBase64String($clipDarkMob.result.data))
    Write-Host "Saved qa_iqama_badge_ar_dark_mobile.png"

    # Test 1C: Light Mode Desktop (1280x800) - Preservation Check
    Exec-Js "document.documentElement.removeAttribute('data-theme'); document.documentElement.setAttribute('data-theme', 'light');" | Out-Null
    [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 1280; height = 800; deviceScaleFactor = 1; mobile = $false })
    Start-Sleep -Milliseconds 400
    Exec-Js "document.querySelector('.calc-status-badge').scrollIntoView({block: 'center'});" | Out-Null
    Start-Sleep -Milliseconds 300

    $lightDesk = Exec-Js $badgeExtractScript
    $qaMetrics["light_desktop"] = $lightDesk

    $clipLightDesk = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_iqama_badge_ar_light_desktop.png"), [System.Convert]::FromBase64String($clipLightDesk.result.data))
    Write-Host "Saved qa_iqama_badge_ar_light_desktop.png"

    # Test 1D: Light Mode Mobile (390x844) - Preservation Check
    [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 390; height = 844; deviceScaleFactor = 2; mobile = $true })
    Start-Sleep -Milliseconds 400
    Exec-Js "document.querySelector('.calc-status-badge').scrollIntoView({block: 'center'});" | Out-Null
    Start-Sleep -Milliseconds 300

    $lightMob = Exec-Js $badgeExtractScript
    $qaMetrics["light_mobile"] = $lightMob

    $clipLightMob = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_iqama_badge_ar_light_mobile.png"), [System.Convert]::FromBase64String($clipLightMob.result.data))
    Write-Host "Saved qa_iqama_badge_ar_light_mobile.png"

    # Test 2: Calculator Functional & Math Verification
    Write-Host "Testing Calculator Functionality..."
    $funcTest = Exec-Js @'
(() => {
    const res = [];
    const durSelect = document.getElementById('iqamaDuration');
    const workerSelect = document.getElementById('workerType');
    const totalEl = document.getElementById('totalIqamaFee');

    if (durSelect && workerSelect && totalEl) {
        // Change duration to 6 months
        durSelect.value = "6";
        calculateHubIqama();
        res.push({ action: 'change_duration_6', total: totalEl.innerText.trim() });

        // Change duration to 12 months
        durSelect.value = "12";
        calculateHubIqama();
        res.push({ action: 'change_duration_12', total: totalEl.innerText.trim() });
    }
    return res;
})()
'@
    $qaMetrics["functional_test"] = $funcTest

    # Save complete QA metrics
    $qaJsonPath = Join-Path $artifactDir "qa_iqama_badge_results.json"
    $qaMetrics | ConvertTo-Json -Depth 6 | Set-Content -Path $qaJsonPath -Encoding UTF8
    Write-Host "QA Results saved to $qaJsonPath"

} finally {
    try {
        if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
            $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait(2000)
        }
    } catch {}
    if ($chromeProcess -and -not $chromeProcess.HasExited) { $chromeProcess.Kill() }
    if ($server -and -not $server.HasExited) { $server.Kill() }
    if (Test-Path $tempProfile) { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue }
}
