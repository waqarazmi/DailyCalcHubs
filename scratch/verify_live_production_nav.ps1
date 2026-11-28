param([int]$CdpPort = 9922)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
$liveResultsFile = Join-Path $artifactDir "live_production_nav_results.json"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_live_qa_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 2000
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
    [void](Send-Cmd "Network.enable")
    [void](Send-Cmd "Network.setBlockedURLs" @{ urls = @("*google-analytics.com*", "*googletagmanager.com*", "*googlesyndication.com*") })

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

    function Navigate-And-Wait($url) {
        [void](Send-Cmd "Page.navigate" @{ url = $url })
        $deadline = (Get-Date).AddSeconds(10)
        while ((Get-Date) -lt $deadline) {
            Start-Sleep -Milliseconds 200
            $state = Exec-Js @"
(() => {
    if (document.readyState !== 'complete') return 'loading';
    const hasNav = !!(document.getElementById('currentCategoryDropdown') || document.getElementById('aboutUsDropdown') || document.querySelector('.main-navigation'));
    return hasNav ? 'ready' : 'waitingNav';
})()
"@
            if ($state -eq 'ready') {
                Start-Sleep -Milliseconds 300
                return
            }
        }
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
            Write-Output "Captured Live: $fileName ($(([System.IO.FileInfo]$filePath).Length) bytes)"
        }
    }

    Set-Viewport 1280 800

    $liveTests = @{
        enHub = $null
        arHub = $null
        enTool = $null
        arTool = $null
        durationTests = @()
        remitHub = $null
        excludedPages = @()
    }

    Write-Output "`n==============================================="
    Write-Output ">>> LIVE PRODUCTION VERIFICATION (dailycalchubs.com) <<<"
    Write-Output "==============================================="

    # 1. Live English Iqama Hub
    Navigate-And-Wait "https://dailycalchubs.com/saudi-iqama-calculator/"
    $liveTests.enHub = Exec-Js @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    const overviewLink = links.length > 0 ? links[0] : null;
    const activeLinks = links.filter(l => l.classList.contains('active'));
    
    return {
        url: window.location.pathname,
        btnPresent: !!catBtn,
        btnText: catBtn ? catBtn.textContent.trim() : null,
        btnActive: catBtn ? catBtn.classList.contains('active') : false,
        totalLinks: links.length,
        overviewText: overviewLink ? overviewLink.textContent.trim() : null,
        overviewHref: overviewLink ? overviewLink.getAttribute('href') : null,
        overviewActive: overviewLink ? overviewLink.classList.contains('active') : false,
        activeLinksCount: activeLinks.length,
        activeLinksTexts: activeLinks.map(l => l.textContent.trim())
    };
})()
"@
    $p1 = ($liveTests.enHub.btnPresent -and $liveTests.enHub.btnActive -and $liveTests.enHub.overviewActive -and $liveTests.enHub.activeLinksCount -eq 1)
    $s1 = if ($p1) { 'PASS' } else { 'FAIL' }
    Write-Output "[$s1] Live EN Iqama Hub: btnActive=$($liveTests.enHub.btnActive), overviewActive=$($liveTests.enHub.overviewActive), activeCount=$($liveTests.enHub.activeLinksCount)"

    # 2. Live Arabic Iqama Hub
    Navigate-And-Wait "https://dailycalchubs.com/ar/saudi-iqama-calculator/"
    $liveTests.arHub = Exec-Js @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    const overviewLink = links.length > 0 ? links[0] : null;
    const activeLinks = links.filter(l => l.classList.contains('active'));
    
    return {
        url: window.location.pathname,
        btnPresent: !!catBtn,
        btnText: catBtn ? catBtn.textContent.trim() : null,
        btnActive: catBtn ? catBtn.classList.contains('active') : false,
        totalLinks: links.length,
        overviewText: overviewLink ? overviewLink.textContent.trim() : null,
        overviewHref: overviewLink ? overviewLink.getAttribute('href') : null,
        overviewActive: overviewLink ? overviewLink.classList.contains('active') : false,
        activeLinksCount: activeLinks.length
    };
})()
"@
    $p2 = ($liveTests.arHub.btnPresent -and $liveTests.arHub.btnActive -and $liveTests.arHub.overviewActive -and $liveTests.arHub.activeLinksCount -eq 1)
    $s2 = if ($p2) { 'PASS' } else { 'FAIL' }
    Write-Output "[$s2] Live AR Iqama Hub: btnActive=$($liveTests.arHub.btnActive), overviewActive=$($liveTests.arHub.overviewActive), activeCount=$($liveTests.arHub.activeLinksCount)"

    # 3. Live English Child Tool
    Navigate-And-Wait "https://dailycalchubs.com/saudi-iqama-calculator/dependent-fee/"
    $liveTests.enTool = Exec-Js @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    const overviewLink = links.length > 0 ? links[0] : null;
    const activeLinks = links.filter(l => l.classList.contains('active'));
    
    return {
        url: window.location.pathname,
        btnPresent: !!catBtn,
        btnText: catBtn ? catBtn.textContent.trim() : null,
        btnActive: catBtn ? catBtn.classList.contains('active') : false,
        overviewActive: overviewLink ? overviewLink.classList.contains('active') : false,
        activeLinksCount: activeLinks.length,
        activeLinkText: activeLinks.length > 0 ? activeLinks[0].textContent.trim() : null,
        activeLinkHref: activeLinks.length > 0 ? activeLinks[0].getAttribute('href') : null
    };
})()
"@
    $p3 = ($liveTests.enTool.btnPresent -and $liveTests.enTool.btnActive -and (-not $liveTests.enTool.overviewActive) -and $liveTests.enTool.activeLinksCount -eq 1)
    $s3 = if ($p3) { 'PASS' } else { 'FAIL' }
    Write-Output "[$s3] Live EN Dependent Fee Tool: overviewActive=$($liveTests.enTool.overviewActive), activeCount=$($liveTests.enTool.activeLinksCount) ('$($liveTests.enTool.activeLinkText)')"

    # 4. Live Arabic Child Tool
    Navigate-And-Wait "https://dailycalchubs.com/ar/saudi-iqama-calculator/dependent-fee/"
    $liveTests.arTool = Exec-Js @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    const overviewLink = links.length > 0 ? links[0] : null;
    const activeLinks = links.filter(l => l.classList.contains('active'));
    
    return {
        url: window.location.pathname,
        btnPresent: !!catBtn,
        btnText: catBtn ? catBtn.textContent.trim() : null,
        btnActive: catBtn ? catBtn.classList.contains('active') : false,
        overviewActive: overviewLink ? overviewLink.classList.contains('active') : false,
        activeLinksCount: activeLinks.length,
        activeLinkText: activeLinks.length > 0 ? activeLinks[0].textContent.trim() : null,
        activeLinkHref: activeLinks.length > 0 ? activeLinks[0].getAttribute('href') : null
    };
})()
"@
    $p4 = ($liveTests.arTool.btnPresent -and $liveTests.arTool.btnActive -and (-not $liveTests.arTool.overviewActive) -and $liveTests.arTool.activeLinksCount -eq 1)
    $s4 = if ($p4) { 'PASS' } else { 'FAIL' }
    Write-Output "[$s4] Live AR Dependent Fee Tool: overviewActive=$($liveTests.arTool.overviewActive), activeCount=$($liveTests.arTool.activeLinksCount) ('$($liveTests.arTool.activeLinkText)')"

    # 5. Live Duration Switching
    Navigate-And-Wait "https://dailycalchubs.com/saudi-iqama-calculator/"
    Exec-Js @"
(() => {
    const btn = Array.from(document.querySelectorAll('.amount-chip-btn')).find(b => b.textContent.includes('3 Months'));
    if (btn) btn.click();
})()
"@
    Start-Sleep -Milliseconds 300
    $durLive3 = Exec-Js @"
(() => {
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    const activeLinks = links.filter(l => l.classList.contains('active'));
    return {
        activeLinksCount: activeLinks.length,
        activeLinkText: activeLinks.length > 0 ? activeLinks[0].textContent.trim() : null,
        activeLinkHref: activeLinks.length > 0 ? activeLinks[0].getAttribute('href') : null
    };
})()
"@
    $liveTests.durationTests += $durLive3
    $p5 = ($durLive3.activeLinksCount -eq 1 -and $durLive3.activeLinkHref -like "*duration=3*")
    $s5 = if ($p5) { 'PASS' } else { 'FAIL' }
    Write-Output "[$s5] Live Duration 3 Click: activeLink='$($durLive3.activeLinkText)' ($($durLive3.activeLinkHref))"

    # 6. Live Remittance Hub
    Navigate-And-Wait "https://dailycalchubs.com/saudi-remittance-calculator/"
    $liveTests.remitHub = Exec-Js @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    const overviewLink = links.length > 0 ? links[0] : null;
    const activeLinks = links.filter(l => l.classList.contains('active'));
    return {
        btnActive: catBtn ? catBtn.classList.contains('active') : false,
        overviewActive: overviewLink ? overviewLink.classList.contains('active') : false,
        activeLinksCount: activeLinks.length
    };
})()
"@
    $p6 = ($liveTests.remitHub.btnActive -and $liveTests.remitHub.overviewActive -and $liveTests.remitHub.activeLinksCount -eq 1)
    $s6 = if ($p6) { 'PASS' } else { 'FAIL' }
    Write-Output "[$s6] Live Remittance Hub: btnActive=$($liveTests.remitHub.btnActive), overviewActive=$($liveTests.remitHub.overviewActive)"

    # 7. Live Excluded Pages
    foreach ($ex in @("/", "/prayer-times/", "/privacy-policy/")) {
        Navigate-And-Wait ("https://dailycalchubs.com" + $ex)
        $exLive = Exec-Js @"
(() => {
    const catDropdown = document.getElementById('currentCategoryDropdown');
    return {
        url: window.location.pathname,
        hasDropdown: !!catDropdown
    };
})()
"@
        $liveTests.excludedPages += $exLive
        $pEx = (-not $exLive.hasDropdown)
        $sEx = if ($pEx) { 'PASS' } else { 'FAIL' }
        Write-Output "[$sEx] Live Excluded Page ${ex}: hasDropdown=$($exLive.hasDropdown)"
    }

    # 8. Live Screenshots
    Write-Output "`n>>> CAPTURING LIVE PRODUCTION SCREENSHOTS <<<"

    # Live Desktop English Hub
    Navigate-And-Wait "https://dailycalchubs.com/saudi-iqama-calculator/"
    Exec-Js @"
(() => {
    const menu = document.getElementById('currentCategoryMenu');
    if (menu) {
        menu.classList.add('show');
        menu.style.display = 'block';
        menu.style.opacity = '1';
        menu.style.visibility = 'visible';
    }
})()
"@
    Start-Sleep -Milliseconds 300
    Capture-Screen "live_prod_nav_en_hub_overview.png" ".header-modern"

    # Live Desktop Arabic Hub
    Navigate-And-Wait "https://dailycalchubs.com/ar/saudi-iqama-calculator/"
    Exec-Js @"
(() => {
    const menu = document.getElementById('currentCategoryMenu');
    if (menu) {
        menu.classList.add('show');
        menu.style.display = 'block';
        menu.style.opacity = '1';
        menu.style.visibility = 'visible';
    }
})()
"@
    Start-Sleep -Milliseconds 300
    Capture-Screen "live_prod_nav_ar_hub_overview.png" ".header-modern"

    # Live Desktop English Tool
    Navigate-And-Wait "https://dailycalchubs.com/saudi-iqama-calculator/dependent-fee/"
    Exec-Js @"
(() => {
    const menu = document.getElementById('currentCategoryMenu');
    if (menu) {
        menu.classList.add('show');
        menu.style.display = 'block';
        menu.style.opacity = '1';
        menu.style.visibility = 'visible';
    }
})()
"@
    Start-Sleep -Milliseconds 300
    Capture-Screen "live_prod_nav_en_tool_active.png" ".header-modern"

    # Live Desktop Arabic Tool
    Navigate-And-Wait "https://dailycalchubs.com/ar/saudi-iqama-calculator/dependent-fee/"
    Exec-Js @"
(() => {
    const menu = document.getElementById('currentCategoryMenu');
    if (menu) {
        menu.classList.add('show');
        menu.style.display = 'block';
        menu.style.opacity = '1';
        menu.style.visibility = 'visible';
    }
})()
"@
    Start-Sleep -Milliseconds 300
    Capture-Screen "live_prod_nav_ar_tool_active.png" ".header-modern"

    # Live Night Mode Hub
    Navigate-And-Wait "https://dailycalchubs.com/saudi-iqama-calculator/"
    Exec-Js @"
(() => {
    document.documentElement.setAttribute('data-theme', 'dark');
    const menu = document.getElementById('currentCategoryMenu');
    if (menu) {
        menu.classList.add('show');
        menu.style.display = 'block';
        menu.style.opacity = '1';
        menu.style.visibility = 'visible';
    }
})()
"@
    Start-Sleep -Milliseconds 300
    Capture-Screen "live_prod_nav_dark_mode_hub.png" ".header-modern"

    # Live Mobile Drawer Hub
    Set-Viewport 390 844
    Navigate-And-Wait "https://dailycalchubs.com/saudi-iqama-calculator/"
    Exec-Js @"
(() => {
    document.documentElement.removeAttribute('data-theme');
    const drawer = document.getElementById('mobileNavDrawer');
    const backdrop = document.getElementById('mobileNavBackdrop');
    if (drawer) drawer.classList.add('open');
    if (backdrop) backdrop.classList.add('show');
    const accItem = document.querySelector('.mobile-accordion-item[data-cat="iqama"]');
    if (accItem) {
        accItem.classList.add('active');
        const content = accItem.querySelector('.mobile-accordion-content');
        if (content) {
            content.style.maxHeight = '800px';
            content.style.display = 'block';
        }
    }
})()
"@
    Start-Sleep -Milliseconds 400
    Capture-Screen "live_prod_nav_mobile_hub.png" "#mobileNavDrawer"

    $liveTests | ConvertTo-Json -Depth 5 | Set-Content -Path $liveResultsFile -Encoding UTF8
    Write-Output "`nSaved live verification results to $liveResultsFile"

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
