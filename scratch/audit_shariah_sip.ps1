param([int]$HttpPort = 8089, [int]$CdpPort = 9897)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"

# Kill existing processes
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

# Start local HTTP server
$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_sip_audit_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 1000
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
            Write-Output "Captured: $fileName ($(([System.IO.FileInfo]$filePath).Length) bytes)"
        }
    }

    $auditResults = @{
        timestamp = (Get-Date).ToString("o")
        english = @{}
        arabic = @{}
    }

    # =========================================================================
    # 1. AUDIT ENGLISH PAGE
    # =========================================================================
    Write-Output "--- Navigating to English Shariah SIP Calculator ---"
    Set-Viewport 1280 800
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/shariah-sip-calculator/" })
    Start-Sleep -Seconds 2

    $analysisScript = @'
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
        const lum = getLuminance(rgb.r, rgb.g, rgb.b);
        return lum > 0.35;
    }

    function extractElementStyles(el) {
        if (!el) return null;
        const cs = window.getComputedStyle(el);
        const bgRgb = parseRgb(cs.backgroundColor);
        const textRgb = parseRgb(cs.color);
        const borderRgb = parseRgb(cs.borderColor);
        const contrast = getContrast(textRgb, bgRgb);
        const isLight = isLightSurface(bgRgb);

        return {
            tag: el.tagName.toLowerCase(),
            text: el.innerText ? el.innerText.trim() : "",
            className: el.className,
            id: el.id || null,
            backgroundColor: cs.backgroundColor,
            color: cs.color,
            borderColor: cs.borderColor,
            borderWidth: cs.borderWidth,
            boxShadow: cs.boxShadow,
            borderRadius: cs.borderRadius,
            fontSize: cs.fontSize,
            contrastRatio: contrast,
            isLightSurface: isLight
        };
    }

    function getChipGroupInfo(selector) {
        return Array.from(document.querySelectorAll(selector)).map(el => {
            return extractElementStyles(el);
        });
    }

    return {
        theme: document.documentElement.getAttribute('data-theme') || 'light',
        activeTab: document.getElementById('tabContentSip')?.style.display !== 'none' ? 'sip' : 'goal',
        showcaseSection: extractElementStyles(document.querySelector('.interactive-showcase-section')),
        tabNav: extractElementStyles(document.querySelector('.tabs-nav')),
        activeTabBtn: extractElementStyles(document.querySelector('.tab-btn.active')),
        inactiveTabBtn: extractElementStyles(document.querySelector('.tab-btn:not(.active)')),
        
        tab1Chips: {
            monthly: getChipGroupInfo('#tabContentSip .mini-form-group:nth-child(1) .mini-chip-btn'),
            returns: getChipGroupInfo('#tabContentSip .mini-form-group:nth-child(2) .mini-chip-btn'),
            years: getChipGroupInfo('#tabContentSip .mini-form-group:nth-child(3) .mini-chip-btn')
        },
        tab1ResultBox: extractElementStyles(document.querySelector('#tabContentSip .mini-result-box')),
        tab1ResultVal: extractElementStyles(document.querySelector('#resHubSipCorpus')),
        tab1ResultLabel: extractElementStyles(document.querySelector('#tabContentSip .mini-result-label')),
        tab1SubStats: extractElementStyles(document.querySelector('#tabContentSip .mini-sub-stats')),

        tab2Chips: {
            target: getChipGroupInfo('#tabContentGoal .mini-form-group:nth-child(1) .mini-chip-btn'),
            returns: getChipGroupInfo('#tabContentGoal .mini-form-group:nth-child(2) .mini-chip-btn'),
            years: getChipGroupInfo('#tabContentGoal .mini-form-group:nth-child(3) .mini-chip-btn')
        },
        tab2ResultBox: extractElementStyles(document.querySelector('#tabContentGoal .mini-result-box')),
        tab2ResultVal: extractElementStyles(document.querySelector('#resHubGoalMonthly')),
        tab2ResultLabel: extractElementStyles(document.querySelector('#tabContentGoal .mini-result-label')),
        tab2SubStats: extractElementStyles(document.querySelector('#tabContentGoal .mini-sub-stats')),

        disclaimerAlert: extractElementStyles(document.querySelector('.disclaimer-box-important')),
        formulaCard: extractElementStyles(document.querySelector('.formula-highlight-card')),
        featureCard: extractElementStyles(document.querySelector('.feature-card')),
        featureCardIcon: extractElementStyles(document.querySelector('.card-top-icon-box'))
    };
})()
'@

    # English Light Mode Tab 1
    Write-Output "Extracting English Light Mode..."
    $auditResults.english.light_tab1 = Exec-Js $analysisScript
    Capture-Screen "audit_en_light_tab1.png" ".interactive-showcase-section"

    # Switch to Dark Mode on English
    Write-Output "Toggling Night Mode on English..."
    [void](Exec-Js "document.documentElement.setAttribute('data-theme', 'dark'); localStorage.setItem('dch_theme', 'dark');")
    Start-Sleep -Milliseconds 500
    $auditResults.english.dark_tab1 = Exec-Js $analysisScript
    Capture-Screen "audit_en_dark_tab1.png" ".interactive-showcase-section"

    # Switch to Tab 2 on English
    Write-Output "Switching to Tab 2 (Target Goal Planner) on English..."
    [void](Exec-Js "switchTab('goal');")
    Start-Sleep -Milliseconds 500
    $auditResults.english.dark_tab2 = Exec-Js $analysisScript
    Capture-Screen "audit_en_dark_tab2.png" ".interactive-showcase-section"

    # Capture English Mobile Dark Tab 2
    Set-Viewport 390 844
    Start-Sleep -Milliseconds 500
    Capture-Screen "audit_en_dark_tab2_mobile.png" ".interactive-showcase-section"
    Set-Viewport 1280 800

    # =========================================================================
    # 2. AUDIT ARABIC PAGE
    # =========================================================================
    Write-Output "--- Navigating to Arabic Shariah SIP Calculator ---"
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/ar/shariah-sip-calculator/" })
    Start-Sleep -Seconds 2

    # Arabic analysis script
    $arabicAnalysisScript = @'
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
        const lum = getLuminance(rgb.r, rgb.g, rgb.b);
        return lum > 0.35;
    }

    function extractElementStyles(el) {
        if (!el) return null;
        const cs = window.getComputedStyle(el);
        const bgRgb = parseRgb(cs.backgroundColor);
        const textRgb = parseRgb(cs.color);
        const borderRgb = parseRgb(cs.borderColor);
        const contrast = getContrast(textRgb, bgRgb);
        const isLight = isLightSurface(bgRgb);

        return {
            tag: el.tagName.toLowerCase(),
            text: el.innerText ? el.innerText.trim().substring(0, 80) : "",
            className: el.className,
            id: el.id || null,
            backgroundColor: cs.backgroundColor,
            color: cs.color,
            borderColor: cs.borderColor,
            borderWidth: cs.borderWidth,
            boxShadow: cs.boxShadow,
            borderRadius: cs.borderRadius,
            fontSize: cs.fontSize,
            contrastRatio: contrast,
            isLightSurface: isLight
        };
    }

    function getChipGroupInfo(selector) {
        return Array.from(document.querySelectorAll(selector)).map(el => {
            return extractElementStyles(el);
        });
    }

    function getResultCards(containerSelector) {
        const container = document.querySelector(containerSelector);
        if (!container) return [];
        return Array.from(container.querySelectorAll('.sip-result-card')).map(card => {
            return {
                card: extractElementStyles(card),
                label: extractElementStyles(card.querySelector('.sip-result-label')),
                val: extractElementStyles(card.querySelector('.sip-result-val')),
                sub: extractElementStyles(card.querySelector('.sip-result-sub'))
            };
        });
    }

    const formulaDiv = document.querySelector('article.seo-content-section div[style*="font-family:monospace"]');

    return {
        theme: document.documentElement.getAttribute('data-theme') || 'light',
        activeTab: document.getElementById('tabContentSip')?.style.display !== 'none' ? 'sip' : 'goal',
        showcaseSection: extractElementStyles(document.querySelector('.interactive-showcase-section')),
        tabNav: extractElementStyles(document.querySelector('.interactive-tabs')),
        activeTabBtn: extractElementStyles(document.querySelector('.interactive-tabs .tab-btn.active')),
        inactiveTabBtn: extractElementStyles(document.querySelector('.interactive-tabs .tab-btn:not(.active)')),

        tab1Chips: {
            monthly: getChipGroupInfo('#tabContentSip .calc-input-group:nth-child(1) .amount-chip-btn'),
            returns: getChipGroupInfo('#tabContentSip .calc-input-group:nth-child(2) .amount-chip-btn'),
            years: getChipGroupInfo('#tabContentSip .calc-input-group:nth-child(3) .amount-chip-btn')
        },
        tab1ResultCards: getResultCards('#resultsSipWrap'),

        tab2Chips: {
            target: getChipGroupInfo('#tabContentGoal .calc-input-group:nth-child(1) .amount-chip-btn'),
            returns: getChipGroupInfo('#tabContentGoal .calc-input-group:nth-child(2) .amount-chip-btn'),
            years: getChipGroupInfo('#tabContentGoal .calc-input-group:nth-child(3) .amount-chip-btn')
        },
        tab2ResultCards: getResultCards('#resultsGoalWrap'),

        disclaimerBox: extractElementStyles(document.querySelector('.shariah-disclaimer-box')),
        formulaDiv: extractElementStyles(formulaDiv),
        toolCard: extractElementStyles(document.querySelector('.tool-card')),
        toolCardIcon: extractElementStyles(document.querySelector('.tool-card-icon'))
    };
})()
'@

    # Arabic Light Mode Tab 1
    Write-Output "Extracting Arabic Light Mode..."
    $auditResults.arabic.light_tab1 = Exec-Js $arabicAnalysisScript
    Capture-Screen "audit_ar_light_tab1.png" ".interactive-showcase-section"

    # Switch to Dark Mode on Arabic
    Write-Output "Toggling Night Mode on Arabic..."
    [void](Exec-Js "document.documentElement.setAttribute('data-theme', 'dark'); localStorage.setItem('dch_theme', 'dark');")
    Start-Sleep -Milliseconds 500
    $auditResults.arabic.dark_tab1 = Exec-Js $arabicAnalysisScript
    Capture-Screen "audit_ar_dark_tab1.png" ".interactive-showcase-section"

    # Switch to Tab 2 on Arabic
    Write-Output "Switching to Tab 2 (Target Goal Planner) on Arabic..."
    [void](Exec-Js "switchTab('goal');")
    Start-Sleep -Milliseconds 500
    $auditResults.arabic.dark_tab2 = Exec-Js $arabicAnalysisScript
    Capture-Screen "audit_ar_dark_tab2.png" ".interactive-showcase-section"

    # Capture Arabic Mobile Dark Tab 2
    Set-Viewport 390 844
    Start-Sleep -Milliseconds 500
    Capture-Screen "audit_ar_dark_tab2_mobile.png" ".interactive-showcase-section"

    # Also capture formula box screenshot in Arabic Night Mode
    Set-Viewport 1280 800
    Capture-Screen "audit_ar_dark_formula.png" "article.seo-content-section"

    # Save results JSON
    $jsonPath = Join-Path $artifactDir "audit_shariah_sip_metrics.json"
    $auditResults | ConvertTo-Json -Depth 10 | Set-Content -Path $jsonPath -Encoding UTF8
    Write-Output "Metrics written to: $jsonPath"

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait() }
    if ($chromeProcess) { Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue }
    if ($server) { Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue }
    if ($tempProfile -and (Test-Path $tempProfile)) { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue }
}
