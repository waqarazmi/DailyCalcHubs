param([int]$CdpPort = 9955, [int]$LocalPort = 8089)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
$resultsFile = Join-Path $artifactDir "lang_toggle_init_qa_results.json"

# Start local server
Write-Host "Starting local HTTP server on port $LocalPort..."
$localServerProcess = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $LocalPort" -PassThru
Start-Sleep -Seconds 2

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_lang_init_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 6000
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

    Send-Cmd "Page.enable" | Out-Null
    Send-Cmd "DOM.enable" | Out-Null
    Send-Cmd "CSS.enable" | Out-Null
    Send-Cmd "Performance.enable" | Out-Null

    $testCases = @(
        @{ Name = "Live_EN_Desktop_Light"; Url = "https://dailycalchubs.com/saudi-iqama-calculator/"; Viewport = @{ width = 1280; height = 800; isMobile = $false }; Dark = $false; OpenDrawer = $false },
        @{ Name = "Live_EN_Desktop_Dark";  Url = "https://dailycalchubs.com/saudi-iqama-calculator/"; Viewport = @{ width = 1280; height = 800; isMobile = $false }; Dark = $true;  OpenDrawer = $false },
        @{ Name = "Live_AR_Desktop_Light"; Url = "https://dailycalchubs.com/ar/saudi-iqama-calculator/"; Viewport = @{ width = 1280; height = 800; isMobile = $false }; Dark = $false; OpenDrawer = $false },
        @{ Name = "Live_AR_Desktop_Dark";  Url = "https://dailycalchubs.com/ar/saudi-iqama-calculator/"; Viewport = @{ width = 1280; height = 800; isMobile = $false }; Dark = $true;  OpenDrawer = $false },
        @{ Name = "Live_EN_Mobile_Light";  Url = "https://dailycalchubs.com/saudi-iqama-calculator/"; Viewport = @{ width = 390; height = 844; isMobile = $true };   Dark = $false; OpenDrawer = $false },
        @{ Name = "Live_EN_Mobile_Dark";   Url = "https://dailycalchubs.com/saudi-iqama-calculator/"; Viewport = @{ width = 390; height = 844; isMobile = $true };   Dark = $true;  OpenDrawer = $false },
        @{ Name = "Live_EN_Mobile_Drawer"; Url = "https://dailycalchubs.com/saudi-iqama-calculator/"; Viewport = @{ width = 390; height = 844; isMobile = $true };   Dark = $false; OpenDrawer = $true  },
        @{ Name = "Live_AR_Mobile_Drawer"; Url = "https://dailycalchubs.com/ar/saudi-iqama-calculator/"; Viewport = @{ width = 390; height = 844; isMobile = $true }; Dark = $false; OpenDrawer = $true  },
        @{ Name = "Local_EN_Desktop_Light"; Url = "http://localhost:$LocalPort/saudi-iqama-calculator/"; Viewport = @{ width = 1280; height = 800; isMobile = $false }; Dark = $false; OpenDrawer = $false },
        @{ Name = "Local_AR_Desktop_Light"; Url = "http://localhost:$LocalPort/ar/saudi-iqama-calculator/"; Viewport = @{ width = 1280; height = 800; isMobile = $false }; Dark = $false; OpenDrawer = $false },
        @{ Name = "Local_EN_Mobile_Light";  Url = "http://localhost:$LocalPort/saudi-iqama-calculator/"; Viewport = @{ width = 390; height = 844; isMobile = $true };   Dark = $false; OpenDrawer = $false },
        @{ Name = "Local_EN_Mobile_Drawer"; Url = "http://localhost:$LocalPort/saudi-iqama-calculator/"; Viewport = @{ width = 390; height = 844; isMobile = $true };   Dark = $false; OpenDrawer = $true  }
    )

    $results = @()

    foreach ($tc in $testCases) {
        Write-Host "Running $($tc.Name)..."

        # Set viewport
        Send-Cmd "Emulation.setDeviceMetricsOverride" @{
            width = $tc.Viewport.width
            height = $tc.Viewport.height
            deviceScaleFactor = 1
            mobile = $tc.Viewport.isMobile
        } | Out-Null

        # Navigate
        $navRes = Send-Cmd "Page.navigate" @{ url = $tc.Url }
        Start-Sleep -Milliseconds 800

        # Toggle dark mode if needed
        if ($tc.Dark) {
            Send-Cmd "Runtime.evaluate" @{
                expression = "document.documentElement.setAttribute('data-theme', 'dark'); localStorage.setItem('theme', 'dark');"
            } | Out-Null
            Start-Sleep -Milliseconds 200
        } else {
            Send-Cmd "Runtime.evaluate" @{
                expression = "document.documentElement.removeAttribute('data-theme'); localStorage.removeItem('theme');"
            } | Out-Null
            Start-Sleep -Milliseconds 150
        }

        # If OpenDrawer requested, click mobile hamburger button
        if ($tc.OpenDrawer) {
            Send-Cmd "Runtime.evaluate" @{
                expression = @"
(() => {
    const btn = document.getElementById('mobileMenuBtn') || document.querySelector('.mobile-nav-toggle') || document.querySelector('.mobile-menu-btn');
    if (btn) btn.click();
})()
"@
            } | Out-Null
            Start-Sleep -Milliseconds 400
        }

        # Inspect Language Switch Button metrics
        $evalScript = @"
(() => {
    const headerBtn = document.querySelector('.header-right-actions .lang-switch-btn');
    const drawerBtn = document.querySelector('.mobile-nav-footer .lang-switch-btn');
    
    const getDetails = (el) => {
        if (!el) return null;
        const rect = el.getBoundingClientRect();
        const style = window.getComputedStyle(el);
        const icon = el.querySelector('i');
        const iconStyle = icon ? window.getComputedStyle(icon) : null;
        const textSpan = el.querySelector('span');
        const textStyle = textSpan ? window.getComputedStyle(textSpan) : null;

        return {
            exists: true,
            href: el.getAttribute('href'),
            targetLang: el.getAttribute('lang') || el.getAttribute('hreflang') || '',
            text: (el.innerText || '').trim(),
            rect: { x: Math.round(rect.x), y: Math.round(rect.y), width: Math.round(rect.width), height: Math.round(rect.height) },
            isVisible: rect.width > 0 && rect.height > 0 && style.display !== 'none' && style.visibility !== 'hidden',
            display: style.display,
            visibility: style.visibility,
            opacity: style.opacity,
            bg: style.backgroundColor,
            color: style.color,
            borderColor: style.borderColor,
            fontSize: style.fontSize,
            borderRadius: style.borderRadius,
            iconClass: icon ? icon.className : null,
            iconColor: iconStyle ? iconStyle.color : null,
            textDisplay: textStyle ? textStyle.display : null
        };
    };

    // Performance Timing
    const navEntries = performance.getEntriesByType('navigation');
    const timing = navEntries.length > 0 ? {
        domContentLoaded: Math.round(navEntries[0].domContentLoadedEventEnd),
        loadEvent: Math.round(navEntries[0].loadEventEnd),
        duration: Math.round(navEntries[0].duration)
    } : null;

    // Check Cumulative Layout Shift (CLS)
    let clsValue = 0;
    try {
        const observerEntries = performance.getEntriesByType('layout-shift');
        for (const entry of observerEntries) {
            if (!entry.hadRecentInput) {
                clsValue += entry.value;
            }
        }
    } catch(e) {}

    return {
        url: window.location.href,
        timing: timing,
        cls: clsValue,
        headerBtn: getDetails(headerBtn),
        drawerBtn: getDetails(drawerBtn)
    };
})()
"@

        $evalRes = Send-Cmd "Runtime.evaluate" @{
            expression = $evalScript
            returnByValue = $true
        }

        $val = $null
        if ($evalRes.result -and $evalRes.result.result -and $evalRes.result.result.value) {
            $val = $evalRes.result.result.value
        } elseif ($evalRes.result -and $evalRes.result.value) {
            $val = $evalRes.result.value
        }

        if ($val) {
            $val | Add-Member -MemberType NoteProperty -Name "testName" -Value $tc.Name
            $results += $val
        }

        # Capture screenshot for visual audit
        $ssPath = Join-Path $artifactDir "lang_toggle_$($tc.Name).png"
        $ssRes = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
        if ($ssRes.result -and $ssRes.result.data) {
            [System.IO.File]::WriteAllBytes($ssPath, [System.Convert]::FromBase64String($ssRes.result.data))
            Write-Host "Saved screenshot: $ssPath"
        }
    }

    $results | ConvertTo-Json -Depth 6 | Out-File -FilePath $resultsFile -Encoding UTF8
    Write-Host "QA Results successfully written to $resultsFile (Count: $($results.Count))"
}
finally {
    try { $ws.Dispose() } catch {}
    try { $chromeProcess.Kill() } catch {}
    try { Stop-Process -Id $localServerProcess.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
