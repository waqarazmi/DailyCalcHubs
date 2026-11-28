param([int]$CdpPort = 9944)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
$resultsFile = Join-Path $artifactDir "live_production_no_overview_results.json"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_live_no_ov_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 4000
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

    $liveData = @{
        enHub = $null
        arHub = $null
        remitHub = $null
        enTool = $null
        arTool = $null
        durTests = @()
        excluded = @()
    }

    Write-Output "`n======================================================="
    Write-Output ">>> LIVE PRODUCTION AUDIT (dailycalchubs.com) <<<"
    Write-Output "======================================================="

    # 1. Live English Iqama Hub
    Navigate-And-Wait "https://dailycalchubs.com/saudi-iqama-calculator/"
    $liveData.enHub = Exec-Js @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    
    const hasOverview = links.some(l => {
        const txt = l.textContent.trim().toLowerCase();
        return txt === 'overview' || txt === '\u0646\u0638\u0631\u0629 \u0639\u0627\u0645\u0629';
    });

    const mobAcc = document.querySelector('.mobile-accordion-item[data-cat="iqama"]');
    const mobLinks = Array.from(mobAcc ? mobAcc.querySelectorAll('.mobile-acc-tool-link') : []);
    const mobHasOverview = mobLinks.some(l => {
        const txt = l.textContent.trim().toLowerCase();
        return txt === 'overview' || txt === '\u0646\u0638\u0631\u0629 \u0639\u0627\u0645\u0629';
    });

    return {
        url: window.location.pathname,
        btnPresent: !!catBtn,
        btnActive: catBtn ? catBtn.classList.contains('active') : false,
        btnText: catBtn ? catBtn.textContent.trim() : null,
        totalLinks: links.length,
        hasOverview: hasOverview,
        firstLinkText: links.length > 0 ? links[0].textContent.trim() : null,
        mobTotalLinks: mobLinks.length,
        mobHasOverview: mobHasOverview
    };
})()
"@
    $p1 = ($liveData.enHub.btnPresent -and $liveData.enHub.btnActive -and (-not $liveData.enHub.hasOverview) -and (-not $liveData.enHub.mobHasOverview) -and $liveData.enHub.totalLinks -eq 11)
    $s1 = if ($p1) { "PASS" } else { "FAIL" }
    Write-Output "[$s1] Live EN Iqama Hub: btnActive=$($liveData.enHub.btnActive), hasOverview=$($liveData.enHub.hasOverview), mobHasOverview=$($liveData.enHub.mobHasOverview), totalLinks=$($liveData.enHub.totalLinks), firstTool='$($liveData.enHub.firstLinkText)'"

    # 2. Live Arabic Iqama Hub
    Navigate-And-Wait "https://dailycalchubs.com/ar/saudi-iqama-calculator/"
    $liveData.arHub = Exec-Js @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    
    const hasOverview = links.some(l => {
        const txt = l.textContent.trim().toLowerCase();
        return txt === 'overview' || txt === '\u0646\u0638\u0631\u0629 \u0639\u0627\u0645\u0629';
    });

    const mobAcc = document.querySelector('.mobile-accordion-item[data-cat="iqama"]');
    const mobLinks = Array.from(mobAcc ? mobAcc.querySelectorAll('.mobile-acc-tool-link') : []);
    const mobHasOverview = mobLinks.some(l => {
        const txt = l.textContent.trim().toLowerCase();
        return txt === 'overview' || txt === '\u0646\u0638\u0631\u0629 \u0639\u0627\u0645\u0629';
    });

    return {
        url: window.location.pathname,
        btnPresent: !!catBtn,
        btnActive: catBtn ? catBtn.classList.contains('active') : false,
        btnText: catBtn ? catBtn.textContent.trim() : null,
        totalLinks: links.length,
        hasOverview: hasOverview,
        firstLinkText: links.length > 0 ? links[0].textContent.trim() : null,
        mobTotalLinks: mobLinks.length,
        mobHasOverview: mobHasOverview
    };
})()
"@
    $p2 = ($liveData.arHub.btnPresent -and $liveData.arHub.btnActive -and (-not $liveData.arHub.hasOverview) -and (-not $liveData.arHub.mobHasOverview) -and $liveData.arHub.totalLinks -eq 11)
    $s2 = if ($p2) { "PASS" } else { "FAIL" }
    Write-Output "[$s2] Live AR Iqama Hub: btnActive=$($liveData.arHub.btnActive), hasOverview=$($liveData.arHub.hasOverview), mobHasOverview=$($liveData.arHub.mobHasOverview), totalLinks=$($liveData.arHub.totalLinks), firstTool='$($liveData.arHub.firstLinkText)'"

    # 3. Live Remittance Hub
    Navigate-And-Wait "https://dailycalchubs.com/saudi-remittance-calculator/"
    $liveData.remitHub = Exec-Js @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    
    const hasOverview = links.some(l => {
        const txt = l.textContent.trim().toLowerCase();
        return txt === 'overview' || txt === '\u0646\u0638\u0631\u0629 \u0639\u0627\u0645\u0629';
    });

    return {
        btnActive: catBtn ? catBtn.classList.contains('active') : false,
        btnText: catBtn ? catBtn.textContent.trim() : null,
        totalLinks: links.length,
        hasOverview: hasOverview,
        firstLinkText: links.length > 0 ? links[0].textContent.trim() : null
    };
})()
"@
    $p3 = ($liveData.remitHub.btnActive -and (-not $liveData.remitHub.hasOverview) -and $liveData.remitHub.totalLinks -eq 10)
    $s3 = if ($p3) { "PASS" } else { "FAIL" }
    Write-Output "[$s3] Live Remittance Hub: btnActive=$($liveData.remitHub.btnActive), hasOverview=$($liveData.remitHub.hasOverview), totalLinks=$($liveData.remitHub.totalLinks)"

    # 4. Live English Child Tool
    Navigate-And-Wait "https://dailycalchubs.com/saudi-iqama-calculator/dependent-fee/"
    $liveData.enTool = Exec-Js @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    
    const hasOverview = links.some(l => {
        const txt = l.textContent.trim().toLowerCase();
        return txt === 'overview' || txt === '\u0646\u0638\u0631\u0629 \u0639\u0627\u0645\u0629';
    });
    const activeLinks = links.filter(l => l.classList.contains('active'));

    return {
        btnActive: catBtn ? catBtn.classList.contains('active') : false,
        hasOverview: hasOverview,
        activeLinksCount: activeLinks.length,
        activeLinkText: activeLinks.length > 0 ? activeLinks[0].textContent.trim() : null,
        activeLinkHref: activeLinks.length > 0 ? activeLinks[0].getAttribute('href') : null
    };
})()
"@
    $p4 = ($liveData.enTool.btnActive -and (-not $liveData.enTool.hasOverview) -and $liveData.enTool.activeLinksCount -eq 1)
    $s4 = if ($p4) { "PASS" } else { "FAIL" }
    Write-Output "[$s4] Live EN Dependent Fee: btnActive=$($liveData.enTool.btnActive), hasOverview=$($liveData.enTool.hasOverview), activeCount=$($liveData.enTool.activeLinksCount) ('$($liveData.enTool.activeLinkText)')"

    # 5. Live Arabic Child Tool
    Navigate-And-Wait "https://dailycalchubs.com/ar/saudi-iqama-calculator/dependent-fee/"
    $liveData.arTool = Exec-Js @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    
    const hasOverview = links.some(l => {
        const txt = l.textContent.trim().toLowerCase();
        return txt === 'overview' || txt === '\u0646\u0638\u0631\u0629 \u0639\u0627\u0645\u0629';
    });
    const activeLinks = links.filter(l => l.classList.contains('active'));

    return {
        btnActive: catBtn ? catBtn.classList.contains('active') : false,
        hasOverview: hasOverview,
        activeLinksCount: activeLinks.length,
        activeLinkText: activeLinks.length > 0 ? activeLinks[0].textContent.trim() : null,
        activeLinkHref: activeLinks.length > 0 ? activeLinks[0].getAttribute('href') : null
    };
})()
"@
    $p5 = ($liveData.arTool.btnActive -and (-not $liveData.arTool.hasOverview) -and $liveData.arTool.activeLinksCount -eq 1)
    $s5 = if ($p5) { "PASS" } else { "FAIL" }
    Write-Output "[$s5] Live AR Dependent Fee: btnActive=$($liveData.arTool.btnActive), hasOverview=$($liveData.arTool.hasOverview), activeCount=$($liveData.arTool.activeLinksCount) ('$($liveData.arTool.activeLinkText)')"

    # 6. Live Duration Switch
    Navigate-And-Wait "https://dailycalchubs.com/saudi-iqama-calculator/"
    Exec-Js @"
(() => {
    const btn = Array.from(document.querySelectorAll('.amount-chip-btn')).find(b => b.textContent.includes('3 Months'));
    if (btn) btn.click();
})()
"@
    Start-Sleep -Milliseconds 300
    $liveDur3 = Exec-Js @"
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
    $liveData.durTests += $liveDur3
    $p6 = ($liveDur3.activeLinksCount -eq 1 -and $liveDur3.activeLinkHref -like "*duration=3*")
    $s6 = if ($p6) { "PASS" } else { "FAIL" }
    Write-Output "[$s6] Live Duration 3 Click: activeLinkText='$($liveDur3.activeLinkText)', activeHref='$($liveDur3.activeLinkHref)'"

    # 7. Live Excluded Pages
    foreach ($ex in @("/", "/prayer-times/", "/privacy-policy/")) {
        Navigate-And-Wait ("https://dailycalchubs.com" + $ex)
        $exCheck = Exec-Js @"
(() => {
    const catDropdown = document.getElementById('currentCategoryDropdown');
    return {
        url: window.location.pathname,
        hasDropdown: !!catDropdown
    };
})()
"@
        $liveData.excluded += $exCheck
        $pEx = (-not $exCheck.hasDropdown)
        $sEx = if ($pEx) { "PASS" } else { "FAIL" }
        Write-Output "[$sEx] Live Excluded Page ${ex}: hasDropdown=$($exCheck.hasDropdown)"
    }

    # 8. Screenshots
    Write-Output "`n>>> CAPTURING LIVE PRODUCTION SCREENSHOTS <<<"

    # Live Desktop EN Hub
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
    Capture-Screen "live_prod_no_ov_en_hub.png" ".header-modern"

    # Live Desktop AR Hub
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
    Capture-Screen "live_prod_no_ov_ar_hub.png" ".header-modern"

    # Live Desktop EN Tool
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
    Capture-Screen "live_prod_no_ov_en_tool.png" ".header-modern"

    # Live Desktop AR Tool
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
    Capture-Screen "live_prod_no_ov_ar_tool.png" ".header-modern"

    # Live Mobile Drawer EN Hub
    Set-Viewport 390 844
    Navigate-And-Wait "https://dailycalchubs.com/saudi-iqama-calculator/"
    Exec-Js @"
(() => {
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
    Capture-Screen "live_prod_no_ov_mobile_hub.png" "#mobileNavDrawer"

    $liveData | ConvertTo-Json -Depth 5 | Set-Content -Path $resultsFile -Encoding UTF8
    Write-Output "`nSaved live verification results to $resultsFile"

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
