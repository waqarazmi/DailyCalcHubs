param([int]$HttpPort = 8089, [int]$CdpPort = 9896)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"

# Stop existing processes
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

# Start local HTTP server
$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_dropdown_audit_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 700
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

    $auditData = @{}

    # Navigate
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/ar/saudi-iqama-calculator/" })
    Start-Sleep -Seconds 2

    $inspectScript = @'
(() => {
    function inspectDropdown(id) {
        const sel = document.getElementById(id);
        if (!sel) return { error: id + ' not found' };
        const rect = sel.getBoundingClientRect();
        const cs = window.getComputedStyle(sel);
        const group = sel.closest('.calc-input-group');
        const groupRect = group ? group.getBoundingClientRect() : null;
        const groupCs = group ? window.getComputedStyle(group) : null;
        const wrap = sel.closest('.calc-input-wrap');
        const wrapRect = wrap ? wrap.getBoundingClientRect() : null;
        const helper = group ? group.querySelector('div[style*="font-size:11.5px"], div[style*="color:#64748b"]') : null;
        const helperRect = helper ? helper.getBoundingClientRect() : null;
        const label = group ? group.querySelector('label') : null;

        const options = Array.from(sel.options).map((opt, i) => {
            const optCs = window.getComputedStyle(opt);
            return {
                index: i,
                value: opt.value,
                text: opt.text,
                selected: opt.selected,
                charLength: opt.text.length,
                color: optCs.color,
                backgroundColor: optCs.backgroundColor
            };
        });

        // Test Canvas text width measurement for Arabic font
        const canvas = document.createElement('canvas');
        const ctx = canvas.getContext('2d');
        ctx.font = cs.fontWeight + ' ' + cs.fontSize + ' ' + cs.fontFamily;
        const optionWidths = options.map(o => ({
            value: o.value,
            text: o.text,
            measuredWidthPx: Math.round(ctx.measureText(o.text).width)
        }));

        return {
            id: id,
            tagName: sel.tagName,
            isNativeSelect: sel.tagName.toLowerCase() === 'select',
            label: label ? label.innerText.trim() : null,
            helperText: helper ? helper.innerText.trim() : null,
            rect: {
                width: Math.round(rect.width),
                height: Math.round(rect.height),
                top: Math.round(rect.top),
                bottom: Math.round(rect.bottom),
                left: Math.round(rect.left),
                right: Math.round(rect.right)
            },
            wrapRect: wrapRect ? {
                width: Math.round(wrapRect.width),
                height: Math.round(wrapRect.height)
            } : null,
            groupRect: groupRect ? {
                width: Math.round(groupRect.width),
                height: Math.round(groupRect.height)
            } : null,
            helperRect: helperRect ? {
                width: Math.round(helperRect.width),
                height: Math.round(helperRect.height),
                top: Math.round(helperRect.top),
                distFromSelectBottom: Math.round(helperRect.top - rect.bottom)
            } : null,
            computedStyles: {
                color: cs.color,
                backgroundColor: cs.backgroundColor,
                borderColor: cs.borderColor,
                borderWidth: cs.borderWidth,
                borderRadius: cs.borderRadius,
                fontSize: cs.fontSize,
                fontWeight: cs.fontWeight,
                fontFamily: cs.fontFamily,
                padding: cs.padding,
                direction: cs.direction,
                textAlign: cs.textAlign,
                position: cs.position,
                zIndex: cs.zIndex,
                overflow: cs.overflow,
                whiteSpace: cs.whiteSpace
            },
            groupStyles: groupCs ? {
                display: groupCs.display,
                position: groupCs.position,
                zIndex: groupCs.zIndex,
                overflow: groupCs.overflow
            } : null,
            optionsCount: sel.options.length,
            options: options,
            textWidthMeasurements: optionWidths
        };
    }

    return {
        gridInfo: (() => {
            const grid = document.querySelector('.iqama-grid');
            if (!grid) return null;
            const cs = window.getComputedStyle(grid);
            const r = grid.getBoundingClientRect();
            return {
                display: cs.display,
                gridTemplateColumns: cs.gridTemplateColumns,
                gap: cs.gap,
                width: Math.round(r.width),
                height: Math.round(r.height)
            };
        })(),
        dropdownA: inspectDropdown('workerType'),
        dropdownB: inspectDropdown('maktabCategory')
    };
})()
'@

    # Test Matrix: Desktop Light, Desktop Dark, Mobile Light, Mobile Dark
    $viewports = @(
        @{ Name = "desktop"; Width = 1280; Height = 800; Mobile = $false; Scale = 1 },
        @{ Name = "mobile"; Width = 390; Height = 844; Mobile = $true; Scale = 2 }
    )

    foreach ($vp in $viewports) {
        [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{
            width = $vp.Width
            height = $vp.Height
            deviceScaleFactor = $vp.Scale
            mobile = $vp.Mobile
        })
        Start-Sleep -Milliseconds 400

        foreach ($theme in @("light", "dark")) {
            $key = "$($vp.Name)_$theme"
            Write-Host "Auditing $key..."

            if ($theme -eq "dark") {
                Exec-Js "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
            } else {
                Exec-Js "document.documentElement.removeAttribute('data-theme'); document.documentElement.setAttribute('data-theme', 'light');" | Out-Null
            }
            Start-Sleep -Milliseconds 300

            # Scroll into view
            Exec-Js "document.querySelector('.iqama-grid').scrollIntoView({block: 'center'});" | Out-Null
            Start-Sleep -Milliseconds 300

            $data = Exec-Js $inspectScript
            $auditData[$key] = $data

            # Capture screenshot
            $ssName = "audit_iqama_dropdowns_${key}.png"
            $ssPath = Join-Path $artifactDir $ssName
            $clip = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
            if ($clip.result.data) {
                [System.IO.File]::WriteAllBytes($ssPath, [System.Convert]::FromBase64String($clip.result.data))
                Write-Host "  Saved screenshot: $ssName"
            }
        }
    }

    # Save complete JSON
    $jsonPath = Join-Path $artifactDir "audit_iqama_dropdowns_data.json"
    $auditData | ConvertTo-Json -Depth 8 | Set-Content -Path $jsonPath -Encoding UTF8
    Write-Host "Audit data written to $jsonPath"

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
