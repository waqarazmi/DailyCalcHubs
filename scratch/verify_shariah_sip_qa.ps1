param([int]$HttpPort = 8089, [int]$CdpPort = 9896)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"

# Kill existing processes
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

# Start local HTTP server
$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_qa_fix_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 3000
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
        $res = Send-Cmd "Runtime.evaluate" @{ expression = $script; returnByValue = $true; awaitPromise = $true }
        if ($res.result.result.value) { return $res.result.result.value }
        if ($res.result.value) { return $res.result.value }
        return $res
    }

    function Set-Viewport($width, $height) {
        [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{
            width = $width
            height = $height
            deviceScaleFactor = 2
            mobile = ($width -lt 600)
        })
    }

    function Capture-Screen($fileName, $clipSelector = $null) {
        $filePath = Join-Path $artifactDir $fileName
        $params = @{ format = "png" }
        if ($clipSelector) {
            $clipJs = @"
(() => {
    const el = document.querySelector('$clipSelector');
    if (!el) return null;
    const r = el.getBoundingClientRect();
    return { x: Math.max(0, r.x), y: Math.max(0, r.y), width: r.width, height: r.height, scale: 1 };
})()
"@
            $clip = Exec-Js $clipJs
            if ($clip -and $clip.width -gt 0 -and $clip.height -gt 0) {
                $params.clip = $clip
            }
        }
        $shot = Send-Cmd "Page.captureScreenshot" $params
        if ($shot.result.data) {
            [System.IO.File]::WriteAllBytes($filePath, [System.Convert]::FromBase64String($shot.result.data))
            Write-Output "Captured: $fileName"
        }
    }

    $qaResults = @{
        timestamp = (Get-Date).ToString("o")
        english = @{}
        arabic = @{}
    }

    # =========================================================================
    # 1. QA ENGLISH PAGE
    # =========================================================================
    Write-Output "--- Testing English Page Post-Fix ---"
    Set-Viewport 1280 800
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/shariah-sip-calculator/" })
    Start-Sleep -Seconds 2

    $chipAuditScript = @'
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
        if (!m) return { r: 0, g: 0, b: 0, a: 1 };
        return { r: parseInt(m[1]), g: parseInt(m[2]), b: parseInt(m[3]) };
    }
    function getContrast(rgb1, rgb2) {
        const l1 = getLuminance(rgb1.r, rgb1.g, rgb1.b);
        const l2 = getLuminance(rgb2.r, rgb2.g, rgb2.b);
        const lighter = Math.max(l1, l2);
        const darker = Math.min(l1, l2);
        return parseFloat(((lighter + 0.05) / (darker + 0.05)).toFixed(2));
    }
    function isLightSurface(rgb) {
        return getLuminance(rgb.r, rgb.g, rgb.b) > 0.35;
    }
    function analyzeChips(selector) {
        return Array.from(document.querySelectorAll(selector)).map(el => {
            const cs = window.getComputedStyle(el);
            const bgRgb = parseRgb(cs.backgroundColor);
            const textRgb = parseRgb(cs.color);
            return {
                text: el.innerText.trim(),
                bg: cs.backgroundColor,
                color: cs.color,
                border: cs.borderColor,
                contrast: getContrast(textRgb, bgRgb),
                isLight: isLightSurface(bgRgb)
            };
        });
    }
    return {
        theme: document.documentElement.getAttribute('data-theme') || 'light',
        tab2TargetChips: analyzeChips('#tabContentGoal .mini-form-group:nth-child(1) .mini-chip-btn'),
        tab2ReturnChips: analyzeChips('#tabContentGoal .mini-form-group:nth-child(2) .mini-chip-btn'),
        tab2YearChips: analyzeChips('#tabContentGoal .mini-form-group:nth-child(3) .mini-chip-btn')
    };
})()
'@

    # Verify Light Mode preservation on English Tab 2
    [void](Exec-Js "switchTab('goal');")
    Start-Sleep -Milliseconds 300
    $qaResults.english.light_tab2 = Exec-Js $chipAuditScript
    Capture-Screen "qa_en_light_tab2.png" ".interactive-showcase-section"

    # Switch to Dark Mode on English
    [void](Exec-Js "document.documentElement.setAttribute('data-theme', 'dark');")
    Start-Sleep -Milliseconds 300
    $qaResults.english.dark_tab2 = Exec-Js $chipAuditScript
    Capture-Screen "qa_en_dark_tab2.png" ".interactive-showcase-section"

    # Test clicking Tab 2 preset in Dark Mode (e.g., 250k, 12% Growth, 15 Yrs)
    Write-Output "Testing English Tab 2 interactions..."
    $calcBefore = Exec-Js "document.getElementById('resHubGoalMonthly').innerText;"
    [void](Exec-Js "setHubGoalTarget(250000); setHubGoalReturn(12); setHubGoalYears(15);")
    $calcAfter = Exec-Js "document.getElementById('resHubGoalMonthly').innerText;"
    $qaResults.english.calc_test = @{
        before = $calcBefore
        after = $calcAfter
        monthlyInput = Exec-Js "document.getElementById('hubGoalTarget').value;"
        returnInput = Exec-Js "document.getElementById('hubGoalReturn').value;"
        yearsInput = Exec-Js "document.getElementById('hubGoalYears').value;"
    }

    # Mobile English Tab 2 Dark
    Set-Viewport 390 844
    Start-Sleep -Milliseconds 300
    Capture-Screen "qa_en_dark_tab2_mobile.png" ".interactive-showcase-section"
    Set-Viewport 1280 800

    # =========================================================================
    # 2. QA ARABIC PAGE
    # =========================================================================
    Write-Output "--- Testing Arabic Page Post-Fix ---"
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/ar/shariah-sip-calculator/" })
    Start-Sleep -Seconds 2

    $arabicCardAuditScript = @'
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
        if (!m) return { r: 0, g: 0, b: 0, a: 1 };
        return { r: parseInt(m[1]), g: parseInt(m[2]), b: parseInt(m[3]) };
    }
    function getContrast(rgb1, rgb2) {
        const l1 = getLuminance(rgb1.r, rgb1.g, rgb1.b);
        const l2 = getLuminance(rgb2.r, rgb2.g, rgb2.b);
        const lighter = Math.max(l1, l2);
        const darker = Math.min(l1, l2);
        return parseFloat(((lighter + 0.05) / (darker + 0.05)).toFixed(2));
    }
    function isLightSurface(rgb) {
        return getLuminance(rgb.r, rgb.g, rgb.b) > 0.35;
    }
    function extractCard(cardEl) {
        if (!cardEl) return null;
        const cs = window.getComputedStyle(cardEl);
        const bgRgb = parseRgb(cs.backgroundColor);
        const labelEl = cardEl.querySelector('.sip-result-label');
        const valEl = cardEl.querySelector('.sip-result-val');
        const subEl = cardEl.querySelector('.sip-result-sub');

        const labelCs = labelEl ? window.getComputedStyle(labelEl) : null;
        const valCs = valEl ? window.getComputedStyle(valEl) : null;
        const subCs = subEl ? window.getComputedStyle(subEl) : null;

        const labelRgb = labelCs ? parseRgb(labelCs.color) : null;
        const valRgb = valCs ? parseRgb(valCs.color) : null;
        const subRgb = subCs ? parseRgb(subCs.color) : null;

        return {
            bg: cs.backgroundColor,
            border: cs.borderColor,
            isLight: isLightSurface(bgRgb),
            label: labelEl ? { text: labelEl.innerText.trim(), color: labelCs.color, contrast: getContrast(labelRgb, bgRgb) } : null,
            val: valEl ? { text: valEl.innerText.trim(), color: valCs.color, contrast: getContrast(valRgb, bgRgb) } : null,
            sub: subEl ? { text: subEl.innerText.trim(), color: subCs.color, contrast: getContrast(subRgb, bgRgb) } : null
        };
    }

    const cards = document.querySelectorAll('#resultsGoalWrap .sip-result-card');
    return {
        theme: document.documentElement.getAttribute('data-theme') || 'light',
        card1Highlight: extractCard(cards[0]),
        card2Principal: extractCard(cards[1]),
        card3Gains: extractCard(cards[2])
    };
})()
'@

    # Verify Light Mode preservation on Arabic Tab 2
    [void](Exec-Js "switchTab('goal');")
    Start-Sleep -Milliseconds 300
    $qaResults.arabic.light_tab2 = Exec-Js $arabicCardAuditScript
    Capture-Screen "qa_ar_light_tab2.png" ".interactive-showcase-section"

    # Switch to Dark Mode on Arabic
    [void](Exec-Js "document.documentElement.setAttribute('data-theme', 'dark');")
    Start-Sleep -Milliseconds 300
    $qaResults.arabic.dark_tab2 = Exec-Js $arabicCardAuditScript
    Capture-Screen "qa_ar_dark_tab2.png" ".interactive-showcase-section"

    # Test clicking Tab 2 preset in Arabic (e.g., 250 ألف ر.س, 12% نمو, 15 سنة)
    Write-Output "Testing Arabic Tab 2 interactions..."
    $arCalcBefore = Exec-Js "document.getElementById('resHubGoalMonthly').innerText;"
    [void](Exec-Js "setHubGoalTarget(250000); setHubGoalReturn(12); setHubGoalYears(15);")
    $arCalcAfter = Exec-Js "document.getElementById('resHubGoalMonthly').innerText;"
    $qaResults.arabic.calc_test = @{
        before = $arCalcBefore
        after = $arCalcAfter
        monthlyInput = Exec-Js "document.getElementById('hubGoalTarget').value;"
        returnInput = Exec-Js "document.getElementById('hubGoalReturn').value;"
        yearsInput = Exec-Js "document.getElementById('hubGoalYears').value;"
    }

    # Mobile Arabic Tab 2 Dark
    Set-Viewport 390 844
    Start-Sleep -Milliseconds 300
    Capture-Screen "qa_ar_dark_tab2_mobile.png" ".interactive-showcase-section"
    Set-Viewport 1280 800

    # Save QA results JSON
    $qaJsonPath = Join-Path $artifactDir "qa_shariah_sip_fix_results.json"
    $qaResults | ConvertTo-Json -Depth 10 | Set-Content -Path $qaJsonPath -Encoding UTF8
    Write-Output "QA metrics written to: $qaJsonPath"

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait() }
    if ($chromeProcess) { Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue }
    if ($server) { Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue }
    if ($tempProfile -and (Test-Path $tempProfile)) { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue }
}
