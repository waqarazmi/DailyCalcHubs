param([int]$HttpPort = 8089, [int]$CdpPort = 9888)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"

# Stop existing processes
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

# Start local HTTP server
$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_preview_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 100
    function Send-Cmd($method, $params = @{}) {
        $script:cmdId++
        $id = $script:cmdId
        $msg = @{ id = $id; method = $method; params = $params } | ConvertTo-Json -Compress
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($msg)
        $ws.SendAsync([System.ArraySegment[byte]]::new($bytes), [System.Net.WebSockets.WebSocketMessageType]::Text, $true, [System.Threading.CancellationToken]::None).Wait()
        $buf = New-Object byte[] 2097152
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

    # Test English Hub with remediation preview injected dynamically (in-memory only, no file edits)
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/travel-booking-calculator/" })
    Start-Sleep -Seconds 2

    Exec-Js "switchTravelTab('split');" | Out-Null
    Exec-Js "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
    
    # Inject proposed CSS rule dynamically in-memory
    $injectCss = @'
(() => {
    const style = document.createElement('style');
    style.id = 'remediation-preview';
    style.textContent = 'html[data-theme="dark"] #tabContentSplit .mini-chip-btn { background: #1a233a !important; border: 1px solid #334155 !important; color: #cbd5e1 !important; } html[data-theme="dark"] #tabContentSplit .mini-chip-btn:hover { background: #e11d48 !important; border-color: #e11d48 !important; color: #ffffff !important; }';
    document.head.appendChild(style);
    return style.textContent;
})()
'@
    Exec-Js $injectCss | Out-Null
    Start-Sleep -Milliseconds 300

    [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{
        width = 1280
        height = 800
        deviceScaleFactor = 1
        mobile = $false
    })
    Start-Sleep -Milliseconds 300

    Exec-Js "document.getElementById('tabContentSplit').scrollIntoView({block: 'center'});" | Out-Null
    Start-Sleep -Milliseconds 400

    # Capture preview screenshot
    $ssPath = Join-Path $artifactDir "audit_split_chips_en_remediated_preview_dark.png"
    $clipRes = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    if ($clipRes.result.data) {
        [System.IO.File]::WriteAllBytes($ssPath, [System.Convert]::FromBase64String($clipRes.result.data))
        Write-Host "Saved remediation preview screenshot: $ssPath"
    }

    # Extract preview metrics
    $previewMetrics = Exec-Js @'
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
    const btn = document.querySelector('#tabContentSplit button.mini-chip-btn');
    const cs = window.getComputedStyle(btn);
    const textRgb = parseRgb(cs.color);
    const bgRgb = parseRgb(cs.backgroundColor);
    return {
        color: cs.color,
        backgroundColor: cs.backgroundColor,
        borderColor: cs.borderColor,
        contrast: parseFloat(contrastRatio(textRgb, bgRgb).toFixed(2))
    };
})()
'@
    Write-Host "Remediated Preview Metrics:" ($previewMetrics | ConvertTo-Json)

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
