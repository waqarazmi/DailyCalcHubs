param([int]$HttpPort = 8089, [int]$CdpPort = 9898)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"

# Kill any existing chrome on CdpPort
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

# Start local HTTP server
$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_audit_deep_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 900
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

    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/ar/saudi-iqama-calculator/" })
    Start-Sleep -Seconds 3

    # Comprehensive forensic extraction
    $auditJs = @'
(() => {
    function getLuminance(r, g, b) {
        const a = [r, g, b].map(v => {
            v /= 255;
            return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        });
        return a[0] * 0.2126 + a[1] * 0.7152 + a[2] * 0.0722;
    }

    function parseRgb(colorStr) {
        const m = colorStr.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)/);
        if (!m) return { r: 0, g: 0, b: 0 };
        return { r: parseInt(m[1]), g: parseInt(m[2]), b: parseInt(m[3]) };
    }

    function getContrast(rgb1, rgb2) {
        const l1 = getLuminance(rgb1.r, rgb1.g, rgb1.b);
        const l2 = getLuminance(rgb2.r, rgb2.g, rgb2.b);
        const lighter = Math.max(l1, l2);
        const darker = Math.min(l1, l2);
        return ((lighter + 0.05) / (darker + 0.05)).toFixed(2);
    }

    function analyzeElement(id) {
        const el = document.getElementById(id);
        if (!el) return null;
        const rect = el.getBoundingClientRect();
        const cs = window.getComputedStyle(el);
        const group = el.closest('.calc-input-group');
        const helper = group ? group.querySelector('div[style*="font-size:11.5px"], div[style*="color:#64748b"]') : null;
        const helperCs = helper ? window.getComputedStyle(helper) : null;
        const card = el.closest('.calc-card');
        const cardCs = card ? window.getComputedStyle(card) : null;

        const options = Array.from(el.options).map((o, idx) => {
            const optCs = window.getComputedStyle(o);
            const canvas = document.createElement('canvas');
            const ctx = canvas.getContext('2d');
            ctx.font = cs.fontWeight + ' ' + cs.fontSize + ' ' + cs.fontFamily;
            const textWidth = Math.round(ctx.measureText(o.text).width);

            return {
                index: idx,
                value: o.value,
                text: o.text,
                selected: o.selected,
                charCount: o.text.length,
                renderedWidthPx: textWidth,
                widthExceedsSelectByPx: textWidth - Math.round(rect.width),
                color: optCs.color,
                bgColor: optCs.backgroundColor
            };
        });

        const fgRgb = parseRgb(cs.color);
        const bgRgb = parseRgb(cs.backgroundColor);
        const cardBgRgb = cardCs ? parseRgb(cardCs.backgroundColor) : { r: 255, g: 255, b: 255 };
        const helperFgRgb = helperCs ? parseRgb(helperCs.color) : { r: 100, g: 116, b: 139 };

        return {
            id: id,
            tagName: el.tagName,
            isNative: el.tagName === 'SELECT',
            label: group ? group.querySelector('label').innerText.trim() : '',
            helperText: helper ? helper.innerText.trim() : '',
            dimensions: {
                selectWidth: Math.round(rect.width),
                selectHeight: Math.round(rect.height),
                groupWidth: group ? Math.round(group.getBoundingClientRect().width) : 0,
                groupHeight: group ? Math.round(group.getBoundingClientRect().height) : 0,
                helperHeight: helper ? Math.round(helper.getBoundingClientRect().height) : 0,
                distanceSelectToHelper: helper ? Math.round(helper.getBoundingClientRect().top - rect.bottom) : 0
            },
            colors: {
                selectColor: cs.color,
                selectBg: cs.backgroundColor,
                selectBorder: cs.borderColor,
                cardBg: cardCs ? cardCs.backgroundColor : null,
                helperColor: helperCs ? helperCs.color : null,
                selectContrast: getContrast(fgRgb, bgRgb),
                helperContrastAgainstCard: getContrast(helperFgRgb, cardBgRgb)
            },
            options: options
        };
    }

    return {
        theme: document.documentElement.getAttribute('data-theme') || 'light',
        gridCols: window.getComputedStyle(document.querySelector('.iqama-grid')).gridTemplateColumns,
        dropdownA: analyzeElement('workerType'),
        dropdownB: analyzeElement('maktabCategory')
    };
})()
'@

    $fullAuditReport = @{}

    # 1. Desktop Light (1280x800)
    [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 1280; height = 800; deviceScaleFactor = 1; mobile = $false })
    Exec-Js "document.documentElement.removeAttribute('data-theme'); document.documentElement.setAttribute('data-theme', 'light');" | Out-Null
    Start-Sleep -Milliseconds 500
    Exec-Js "document.querySelector('.calc-card').scrollIntoView({block: 'center'});" | Out-Null
    Start-Sleep -Milliseconds 300
    $fullAuditReport["desktop_light"] = Exec-Js $auditJs
    $ss = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "audit_iqama_desktop_light.png"), [System.Convert]::FromBase64String($ss.result.data))

    # 2. Desktop Dark (1280x800)
    Exec-Js "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 500
    $fullAuditReport["desktop_dark"] = Exec-Js $auditJs
    $ss = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "audit_iqama_desktop_dark.png"), [System.Convert]::FromBase64String($ss.result.data))

    # 3. Mobile Light (390x844)
    [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 390; height = 844; deviceScaleFactor = 2; mobile = $true })
    Exec-Js "document.documentElement.removeAttribute('data-theme'); document.documentElement.setAttribute('data-theme', 'light');" | Out-Null
    Start-Sleep -Milliseconds 500
    Exec-Js "document.querySelector('.calc-card').scrollIntoView({block: 'center'});" | Out-Null
    Start-Sleep -Milliseconds 300
    $fullAuditReport["mobile_light"] = Exec-Js $auditJs
    $ss = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "audit_iqama_mobile_light.png"), [System.Convert]::FromBase64String($ss.result.data))

    # 4. Mobile Dark (390x844)
    Exec-Js "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 500
    $fullAuditReport["mobile_dark"] = Exec-Js $auditJs
    $ss = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "audit_iqama_mobile_dark.png"), [System.Convert]::FromBase64String($ss.result.data))

    $reportPath = Join-Path $artifactDir "audit_iqama_forensic_metrics.json"
    $fullAuditReport | ConvertTo-Json -Depth 8 | Set-Content -Path $reportPath -Encoding UTF8
    Write-Host "Forensic metrics written to $reportPath"

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    if ($chromeProcess -and -not $chromeProcess.HasExited) { $chromeProcess.Kill() }
    if ($server -and -not $server.HasExited) { $server.Kill() }
    if (Test-Path $tempProfile) { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue }
}
