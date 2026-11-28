param([int]$HttpPort = 8089, [int]$CdpPort = 9887)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"

# Stop existing processes on ports
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

# Start local HTTP server if not running
$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_split_audit_" + [System.Guid]::NewGuid().ToString("N"))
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
        if ($res.result.result.value) {
            return $res.result.result.value
        }
        if ($res.result.value) {
            return $res.result.value
        }
        return $res
    }

    $auditResults = @{}

    $testConfigs = @(
        @{ Page = "English"; Url = "http://localhost:$HttpPort/travel-booking-calculator/"; IsAr = $false },
        @{ Page = "Arabic"; Url = "http://localhost:$HttpPort/ar/travel-booking-calculator/"; IsAr = $true }
    )

    foreach ($cfg in $testConfigs) {
        $pName = $cfg.Page
        Write-Host "Auditing $pName Hub..."
        $auditResults[$pName] = @{}

        # Navigate
        [void](Send-Cmd "Page.navigate" @{ url = $cfg.Url })
        Start-Sleep -Seconds 2

        # Switch to split tab
        Exec-Js "switchTravelTab('split');" | Out-Null
        Start-Sleep -Milliseconds 500

        # Run Light and Dark modes
        foreach ($theme in @("light", "dark")) {
            Write-Host "  Theme: $theme"
            if ($theme -eq "dark") {
                Exec-Js "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
            } else {
                Exec-Js "document.documentElement.removeAttribute('data-theme'); document.documentElement.setAttribute('data-theme', 'light');" | Out-Null
            }
            Start-Sleep -Milliseconds 300

            # Viewport Desktop
            [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{
                width = 1280
                height = 800
                deviceScaleFactor = 1
                mobile = $false
            })
            Start-Sleep -Milliseconds 300

            # Extract Chip Metrics via JS
            $extractScript = @"
(() => {
    function parseRgb(colorStr) {
        if (!colorStr) return [0, 0, 0];
        const match = colorStr.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)/);
        if (match) {
            return [parseInt(match[1]), parseInt(match[2]), parseInt(match[3])];
        }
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
        const brightest = Math.max(lum1, lum2);
        const darkest = Math.min(lum1, lum2);
        return (brightest + 0.05) / (darkest + 0.05);
    }

    const splitTab = document.getElementById('tabContentSplit');
    if (!splitTab) return { error: 'tabContentSplit not found' };

    const splitStyle = window.getComputedStyle(splitTab);
    const parentCard = splitTab.closest('.travel-card, .main-calc-card, .interactive-panel, .calculator-card, section') || splitTab.parentElement;
    const parentStyle = parentCard ? window.getComputedStyle(parentCard) : null;

    // find all chip buttons inside tabContentSplit
    const chips = Array.from(splitTab.querySelectorAll('button.mini-chip-btn, button.amount-chip-btn'));
    
    const chipDetails = chips.map((btn, idx) => {
        const cs = window.getComputedStyle(btn);
        const textRgb = parseRgb(cs.color);
        const bgRgb = parseRgb(cs.backgroundColor);
        const parentBgRgb = parentStyle ? parseRgb(parentStyle.backgroundColor) : [255, 255, 255];

        const textVsBg = contrastRatio(textRgb, bgRgb);
        const bgVsParent = contrastRatio(bgRgb, parentBgRgb);

        return {
            index: idx + 1,
            text: btn.innerText.trim(),
            className: btn.className,
            onclick: btn.getAttribute('onclick'),
            color: cs.color,
            backgroundColor: cs.backgroundColor,
            borderColor: cs.borderColor,
            borderWidth: cs.borderWidth,
            fontSize: cs.fontSize,
            fontWeight: cs.fontWeight,
            padding: cs.padding,
            borderRadius: cs.borderRadius,
            textVsBgContrast: parseFloat(textVsBg.toFixed(2)),
            bgVsParentContrast: parseFloat(bgVsParent.toFixed(2)),
            wcagAaPassing: textVsBg >= 4.5
        };
    });

    return {
        tabDisplay: splitStyle.display,
        tabBackground: splitStyle.backgroundColor,
        parentTag: parentCard ? parentCard.tagName : 'unknown',
        parentClass: parentCard ? parentCard.className : '',
        parentBackground: parentStyle ? parentStyle.backgroundColor : '',
        totalChips: chips.length,
        chips: chipDetails
    };
})()
"@
            $metricData = Exec-Js $extractScript
            $modeKey = "${theme}_desktop"
            $auditResults[$pName][$modeKey] = $metricData

            # Capture Desktop Screenshot of the Splitter area
            Exec-Js "document.getElementById('tabContentSplit').scrollIntoView({block: 'center'});" | Out-Null
            Start-Sleep -Milliseconds 400

            $langCode = if ($cfg.IsAr) { "ar" } else { "en" }
            $ssName = "audit_split_chips_${langCode}_${theme}_desktop.png"
            $ssPath = Join-Path $artifactDir $ssName

            $clipRes = Send-Cmd "Page.captureScreenshot" @{
                format = "png"
            }
            if ($clipRes.result.data) {
                [System.IO.File]::WriteAllBytes($ssPath, [System.Convert]::FromBase64String($clipRes.result.data))
                Write-Host "    Saved screenshot: $ssName"
            }

            # If theme is dark, also capture Mobile
            if ($theme -eq "dark") {
                [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{
                    width = 390
                    height = 844
                    deviceScaleFactor = 2
                    mobile = $true
                })
                Start-Sleep -Milliseconds 400
                Exec-Js "document.getElementById('tabContentSplit').scrollIntoView({block: 'center'});" | Out-Null
                Start-Sleep -Milliseconds 300

                $mobileMetric = Exec-Js $extractScript
                $auditResults[$pName]["dark_mobile"] = $mobileMetric

                $mobSsName = "audit_split_chips_${langCode}_dark_mobile.png"
                $mobSsPath = Join-Path $artifactDir $mobSsName
                $mobClipRes = Send-Cmd "Page.captureScreenshot" @{
                    format = "png"
                }
                if ($mobClipRes.result.data) {
                    [System.IO.File]::WriteAllBytes($mobSsPath, [System.Convert]::FromBase64String($mobClipRes.result.data))
                    Write-Host "    Saved mobile screenshot: $mobSsName"
                }
            }
        }
    }

    # Save complete JSON analysis
    $jsonPath = Join-Path $artifactDir "audit_split_chips_metrics.json"
    $auditResults | ConvertTo-Json -Depth 6 | Set-Content -Path $jsonPath -Encoding UTF8
    Write-Host "Metrics written to $jsonPath"

} finally {
    try {
        if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
            $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait(2000)
        }
    } catch {}
    if ($chromeProcess -and -not $chromeProcess.HasExited) {
        $chromeProcess.Kill()
    }
    if ($server -and -not $server.HasExited) {
        $server.Kill()
    }
    if (Test-Path $tempProfile) {
        Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue
    }
}
