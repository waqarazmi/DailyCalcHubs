param([int]$HttpPort = 8089, [int]$CdpPort = 9911)
$ErrorActionPreference = "Stop"

$workspaceRoot = Split-Path -Parent $PSScriptRoot
$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
$resultsFile = Join-Path $artifactDir "verification_category_highlight_results.json"

# Kill existing processes on CDP port
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

# Start local HTTP server
$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_cat_qa_" + [System.Guid]::NewGuid().ToString("N"))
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
        $deadline = (Get-Date).AddSeconds(8)
        while ((Get-Date) -lt $deadline) {
            Start-Sleep -Milliseconds 150
            $state = Exec-Js @"
(() => {
    if (document.readyState !== 'complete') return 'loading';
    const hasNav = !!(document.getElementById('currentCategoryDropdown') || document.getElementById('aboutUsDropdown') || document.querySelector('.main-navigation'));
    return hasNav ? 'ready' : 'waitingNav';
})()
"@
            if ($state -eq 'ready') {
                Start-Sleep -Milliseconds 250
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
            Write-Output "Captured: $fileName ($(([System.IO.FileInfo]$filePath).Length) bytes)"
        }
    }

    # Set Desktop Viewport
    Set-Viewport 1280 800

    # Load categories from navigation-data.json
    $jsonPath = Join-Path $workspaceRoot "navigation-data.json"
    $rawJson = [System.IO.File]::ReadAllText($jsonPath, [System.Text.Encoding]::UTF8)
    $navData = $rawJson | ConvertFrom-Json

    $calcCategories = @($navData.categories | Where-Object { $_.key -ne "prayer" -and $_.key -ne "about" })

    $allResults = @{
        hubs = @()
        childTools = @()
        excluded = @()
        durationSync = @()
        summary = @{
            hubPass = 0
            hubFail = 0
            toolPass = 0
            toolFail = 0
            durationPass = 0
            durationFail = 0
            exPass = 0
            exFail = 0
        }
    }

    # =========================================================================
    # PART 1: 12 BILINGUAL HUBS
    # =========================================================================
    Write-Output "`n=========================================="
    Write-Output ">>> PART 1: 12 BILINGUAL HUBS <<<"
    Write-Output "=========================================="

    foreach ($cat in $calcCategories) {
        # Test English Hub
        $enUrl = $cat.enHub
        $fullEnUrl = "http://localhost:$HttpPort" + $enUrl
        Navigate-And-Wait $fullEnUrl

        $evalEnScript = @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    const overviewLink = links.length > 0 ? links[0] : null;
    const activeLinks = links.filter(l => l.classList.contains('active'));
    
    const mobAcc = document.querySelector('.mobile-accordion-item[data-cat="$($cat.key)"]');
    const mobLinks = Array.from(mobAcc ? mobAcc.querySelectorAll('.mobile-acc-tool-link') : []);
    const mobOverview = mobLinks.length > 0 ? mobLinks[0] : null;
    const mobActiveLinks = mobLinks.filter(l => l.classList.contains('active'));
    
    const hubHref = '$($enUrl)';
    const matchingMobLinks = mobLinks.filter(l => {
        const h = l.getAttribute('href');
        return h === hubHref || (h && h.replace(/\/$/, '') === hubHref.replace(/\/$/, ''));
    });

    return {
        catKey: '$($cat.key)',
        lang: 'en',
        url: window.location.pathname,
        btnPresent: !!catBtn,
        btnText: catBtn ? catBtn.textContent.trim() : null,
        btnActive: catBtn ? catBtn.classList.contains('active') : false,
        totalDropdownLinks: links.length,
        overviewText: overviewLink ? overviewLink.textContent.trim() : null,
        overviewHref: overviewLink ? overviewLink.getAttribute('href') : null,
        overviewActive: overviewLink ? overviewLink.classList.contains('active') : false,
        activeLinksCount: activeLinks.length,
        mobOverviewText: mobOverview ? mobOverview.textContent.trim() : null,
        mobOverviewActive: mobOverview ? mobOverview.classList.contains('active') : false,
        mobActiveLinksCount: mobActiveLinks.length,
        hubHrefOccurrencesInMob: matchingMobLinks.length
    };
})()
"@
        $resEn = Exec-Js $evalEnScript
        $allResults.hubs += $resEn
        $passEn = ($resEn.btnPresent -and $resEn.btnActive -and $resEn.overviewActive -and $resEn.activeLinksCount -eq 1 -and $resEn.mobOverviewActive -and $resEn.hubHrefOccurrencesInMob -eq 1)
        if ($passEn) { $allResults.summary.hubPass++ } else { $allResults.summary.hubFail++ }
        $statusStr = if ($passEn) { "PASS" } else { "FAIL" }
        Write-Output "[$statusStr] EN Hub $($cat.key): overviewActive=$($resEn.overviewActive), activeDropdown=$($resEn.activeLinksCount), mobOverviewActive=$($resEn.mobOverviewActive)"

        # Test Arabic Hub
        $arUrl = $cat.arHub
        $fullArUrl = "http://localhost:$HttpPort" + $arUrl
        Navigate-And-Wait $fullArUrl

        $evalArScript = @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    const overviewLink = links.length > 0 ? links[0] : null;
    const activeLinks = links.filter(l => l.classList.contains('active'));
    
    const mobAcc = document.querySelector('.mobile-accordion-item[data-cat="$($cat.key)"]');
    const mobLinks = Array.from(mobAcc ? mobAcc.querySelectorAll('.mobile-acc-tool-link') : []);
    const mobOverview = mobLinks.length > 0 ? mobLinks[0] : null;
    const mobActiveLinks = mobLinks.filter(l => l.classList.contains('active'));
    
    const hubHref = '$($arUrl)';
    const matchingMobLinks = mobLinks.filter(l => {
        const h = l.getAttribute('href');
        return h === hubHref || (h && h.replace(/\/$/, '') === hubHref.replace(/\/$/, ''));
    });

    return {
        catKey: '$($cat.key)',
        lang: 'ar',
        url: window.location.pathname,
        btnPresent: !!catBtn,
        btnText: catBtn ? catBtn.textContent.trim() : null,
        btnActive: catBtn ? catBtn.classList.contains('active') : false,
        totalDropdownLinks: links.length,
        overviewText: overviewLink ? overviewLink.textContent.trim() : null,
        overviewHref: overviewLink ? overviewLink.getAttribute('href') : null,
        overviewActive: overviewLink ? overviewLink.classList.contains('active') : false,
        activeLinksCount: activeLinks.length,
        mobOverviewText: mobOverview ? mobOverview.textContent.trim() : null,
        mobOverviewActive: mobOverview ? mobOverview.classList.contains('active') : false,
        mobActiveLinksCount: mobActiveLinks.length,
        hubHrefOccurrencesInMob: matchingMobLinks.length
    };
})()
"@
        $resAr = Exec-Js $evalArScript
        $allResults.hubs += $resAr
        $passAr = ($resAr.btnPresent -and $resAr.btnActive -and $resAr.overviewActive -and $resAr.activeLinksCount -eq 1 -and $resAr.mobOverviewActive -and $resAr.hubHrefOccurrencesInMob -eq 1)
        if ($passAr) { $allResults.summary.hubPass++ } else { $allResults.summary.hubFail++ }
        $statusStrAr = if ($passAr) { "PASS" } else { "FAIL" }
        Write-Output "[$statusStrAr] AR Hub $($cat.key): overviewActive=$($resAr.overviewActive), activeDropdown=$($resAr.activeLinksCount), mobOverviewActive=$($resAr.mobOverviewActive)"
    }

    # =========================================================================
    # PART 2: CHILD TOOLS (All Iqama tools + representative across all other categories)
    # =========================================================================
    Write-Output "`n=========================================="
    Write-Output ">>> PART 2: CHILD TOOLS <<<"
    Write-Output "=========================================="

    # Collect tools to test: all tools for iqama, plus 2 tools (first & last) for other categories
    $toolsToTest = @()
    foreach ($cat in $calcCategories) {
        if ($cat.key -eq "iqama") {
            foreach ($t in $cat.enTools) {
                if ($t.url -notlike "*duration=*") {
                    $toolsToTest += @{ cat = $cat.key; lang = "en"; url = $t.url; title = $t.title }
                }
            }
            foreach ($t in $cat.arTools) {
                if ($t.url -notlike "*duration=*") {
                    $toolsToTest += @{ cat = $cat.key; lang = "ar"; url = $t.url; title = $t.title }
                }
            }
        } else {
            # Pick first and last tool
            if ($cat.enTools.Count -gt 0) {
                $toolsToTest += @{ cat = $cat.key; lang = "en"; url = $cat.enTools[0].url; title = $cat.enTools[0].title }
                if ($cat.enTools.Count -gt 1) {
                    $toolsToTest += @{ cat = $cat.key; lang = "en"; url = $cat.enTools[-1].url; title = $cat.enTools[-1].title }
                }
            }
            if ($cat.arTools.Count -gt 0) {
                $toolsToTest += @{ cat = $cat.key; lang = "ar"; url = $cat.arTools[0].url; title = $cat.arTools[0].title }
                if ($cat.arTools.Count -gt 1) {
                    $toolsToTest += @{ cat = $cat.key; lang = "ar"; url = $cat.arTools[-1].url; title = $cat.arTools[-1].title }
                }
            }
        }
    }

    Write-Output "Total Child Tools to test: $($toolsToTest.Count)"

    foreach ($tool in $toolsToTest) {
        $fullUrl = "http://localhost:$HttpPort" + $tool.url
        Navigate-And-Wait $fullUrl

        $evalToolScript = @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    const overviewLink = links.length > 0 ? links[0] : null;
    const activeLinks = links.filter(l => l.classList.contains('active'));
    
    const mobAcc = document.querySelector('.mobile-accordion-item[data-cat="$($tool.cat)"]');
    const mobLinks = Array.from(mobAcc ? mobAcc.querySelectorAll('.mobile-acc-tool-link') : []);
    const mobOverview = mobLinks.length > 0 ? mobLinks[0] : null;
    const mobActiveLinks = mobLinks.filter(l => l.classList.contains('active'));

    return {
        cat: '$($tool.cat)',
        lang: '$($tool.lang)',
        url: window.location.pathname,
        btnPresent: !!catBtn,
        btnActive: catBtn ? catBtn.classList.contains('active') : false,
        btnText: catBtn ? catBtn.textContent.trim() : null,
        overviewActive: overviewLink ? overviewLink.classList.contains('active') : false,
        activeLinksCount: activeLinks.length,
        activeLinkText: activeLinks.length > 0 ? activeLinks[0].textContent.trim() : null,
        activeLinkHref: activeLinks.length > 0 ? activeLinks[0].getAttribute('href') : null,
        mobOverviewActive: mobOverview ? mobOverview.classList.contains('active') : false,
        mobActiveLinksCount: mobActiveLinks.length,
        mobActiveLinkText: mobActiveLinks.length > 0 ? mobActiveLinks[0].textContent.trim() : null,
        mobActiveLinkHref: mobActiveLinks.length > 0 ? mobActiveLinks[0].getAttribute('href') : null
    };
})()
"@
        $resTool = Exec-Js $evalToolScript
        $allResults.childTools += $resTool
        $passTool = ($resTool.btnPresent -and $resTool.btnActive -and (-not $resTool.overviewActive) -and $resTool.activeLinksCount -eq 1 -and (-not $resTool.mobOverviewActive) -and $resTool.mobActiveLinksCount -eq 1)
        if ($passTool) { $allResults.summary.toolPass++ } else { $allResults.summary.toolFail++ }
        $statusStrTool = if ($passTool) { "PASS" } else { "FAIL" }
        Write-Output "[$statusStrTool] $($tool.lang) $($tool.url) -> activeDropdown=$($resTool.activeLinksCount) ('$($resTool.activeLinkText)'), mobActive=$($resTool.mobActiveLinksCount)"
    }

    # =========================================================================
    # PART 3: DURATION TAB SYNCHRONIZATION ON IQAMA
    # =========================================================================
    Write-Output "`n=========================================="
    Write-Output ">>> PART 3: IQAMA DURATION TAB SYNCHRONIZATION <<<"
    Write-Output "=========================================="

    # English Duration Switching
    Navigate-And-Wait "http://localhost:$HttpPort/saudi-iqama-calculator/"

    $durations = @(
        @{ months = 3; label = "3 Months"; expectedMatch = "duration=3" },
        @{ months = 6; label = "6 Months"; expectedMatch = "duration=6" },
        @{ months = 9; label = "9 Months"; expectedMatch = "duration=9" },
        @{ months = 12; label = "12 Months"; expectedMatch = "duration=12" }
    )

    foreach ($d in $durations) {
        $clickJs = @"
(() => {
    const btn = Array.from(document.querySelectorAll('.amount-chip-btn')).find(b => b.textContent.includes('$($d.label)'));
    if (btn) {
        btn.click();
        return true;
    }
    return false;
})()
"@
        $clicked = Exec-Js $clickJs
        Start-Sleep -Milliseconds 250

        $syncCheckJs = @"
(() => {
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    const activeLinks = links.filter(l => l.classList.contains('active'));
    
    const mobAcc = document.querySelector('.mobile-accordion-item[data-cat="iqama"]');
    const mobLinks = Array.from(mobAcc ? mobAcc.querySelectorAll('.mobile-acc-tool-link') : []);
    const mobActiveLinks = mobLinks.filter(l => l.classList.contains('active'));

    return {
        months: $($d.months),
        label: '$($d.label)',
        isClicked: $(if ($clicked) { 'true' } else { 'false' }),
        activeLinksCount: activeLinks.length,
        activeLinkText: activeLinks.length > 0 ? activeLinks[0].textContent.trim() : null,
        activeLinkHref: activeLinks.length > 0 ? activeLinks[0].getAttribute('href') : null,
        mobActiveLinksCount: mobActiveLinks.length,
        mobActiveLinkText: mobActiveLinks.length > 0 ? mobActiveLinks[0].textContent.trim() : null
    };
})()
"@
        $resDur = Exec-Js $syncCheckJs
        $allResults.durationSync += $resDur
        $match = ($resDur.activeLinkHref -like "*$($d.expectedMatch)*")
        $passDur = ($clicked -and $resDur.activeLinksCount -eq 1 -and $match)
        if ($passDur) { $allResults.summary.durationPass++ } else { $allResults.summary.durationFail++ }
        $statusStrDur = if ($passDur) { "PASS" } else { "FAIL" }
        Write-Output "[$statusStrDur] Click '$($d.label)': activeLinkText='$($resDur.activeLinkText)', activeHref='$($resDur.activeLinkHref)'"
    }

    # Arabic Duration Switching
    Navigate-And-Wait "http://localhost:$HttpPort/ar/saudi-iqama-calculator/"
    $arClickJs = @"
(() => {
    const btns = Array.from(document.querySelectorAll('.amount-chip-btn'));
    const btn3 = btns.find(b => b.textContent.includes('3'));
    if (btn3) { btn3.click(); return true; }
    return false;
})()
"@
    $arClicked = Exec-Js $arClickJs
    Start-Sleep -Milliseconds 250
    $arSyncJs = @"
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
    $arSyncRes = Exec-Js $arSyncJs
    $passArDur = ($arClicked -and $arSyncRes.activeLinksCount -eq 1 -and $arSyncRes.activeLinkHref -like "*duration=3*")
    $statusStrArDur = if ($passArDur) { "PASS" } else { "FAIL" }
    Write-Output "[$statusStrArDur] AR Click '3 months': activeLinkText='$($arSyncRes.activeLinkText)', activeHref='$($arSyncRes.activeLinkHref)'"

    # Direct Query Navigation
    Navigate-And-Wait "http://localhost:$HttpPort/saudi-iqama-calculator/?duration=6"
    $directQueryRes = Exec-Js @"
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
    $passDirect = ($directQueryRes.activeLinksCount -eq 1 -and $directQueryRes.activeLinkHref -like "*duration=6*")
    $statusStrDirect = if ($passDirect) { "PASS" } else { "FAIL" }
    Write-Output "[$statusStrDirect] Direct URL '?duration=6': activeLinkText='$($directQueryRes.activeLinkText)', activeHref='$($directQueryRes.activeLinkHref)'"

    # =========================================================================
    # PART 4: EXCLUDED PAGES (Dropdown must NOT be present)
    # =========================================================================
    Write-Output "`n=========================================="
    Write-Output ">>> PART 4: 14 EXCLUDED PAGES <<<"
    Write-Output "=========================================="

    $excludedPages = @(
        "/",
        "/ar/",
        "/prayer-times/",
        "/ar/prayer-times/",
        "/about/",
        "/ar/about/",
        "/contact/",
        "/ar/contact/",
        "/privacy-policy/",
        "/ar/privacy-policy/",
        "/disclaimer/",
        "/ar/disclaimer/",
        "/terms/",
        "/ar/terms/"
    )

    foreach ($ex in $excludedPages) {
        Navigate-And-Wait ("http://localhost:$HttpPort" + $ex)
        $exCheck = Exec-Js @"
(() => {
    const catDropdown = document.getElementById('currentCategoryDropdown');
    const catBtn = document.getElementById('currentCategoryBtn');
    return {
        url: window.location.pathname,
        hasDropdown: !!catDropdown,
        hasBtn: !!catBtn,
        isDisplayed: catDropdown ? (window.getComputedStyle(catDropdown).display !== 'none') : false
    };
})()
"@
        $allResults.excluded += $exCheck
        $passEx = (-not $exCheck.hasDropdown -or -not $exCheck.isDisplayed)
        if ($passEx) { $allResults.summary.exPass++ } else { $allResults.summary.exFail++ }
        $statusStrEx = if ($passEx) { "PASS" } else { "FAIL" }
        Write-Output "[$statusStrEx] Excluded page $ex -> hasDropdown=$($exCheck.hasDropdown)"
    }

    # =========================================================================
    # PART 5: SCREENSHOT EVIDENCE CAPTURE
    # =========================================================================
    Write-Output "`n=========================================="
    Write-Output ">>> PART 5: SCREENSHOT EVIDENCE CAPTURE <<<"
    Write-Output "=========================================="

    Set-Viewport 1280 800

    # 1. Desktop English Hub with Overview active (open menu)
    Navigate-And-Wait "http://localhost:$HttpPort/saudi-iqama-calculator/"
    Exec-Js @"
(() => {
    const btn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    if (btn && menu) {
        menu.classList.add('show');
        menu.style.display = 'block';
        menu.style.opacity = '1';
        menu.style.visibility = 'visible';
    }
})()
"@
    Start-Sleep -Milliseconds 300
    Capture-Screen "nav_en_hub_overview_active.png" ".header-modern"

    # 2. Desktop Arabic Hub with Overview active (open menu)
    Navigate-And-Wait "http://localhost:$HttpPort/ar/saudi-iqama-calculator/"
    Exec-Js @"
(() => {
    const btn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    if (btn && menu) {
        menu.classList.add('show');
        menu.style.display = 'block';
        menu.style.opacity = '1';
        menu.style.visibility = 'visible';
    }
})()
"@
    Start-Sleep -Milliseconds 300
    Capture-Screen "nav_ar_hub_overview_active.png" ".header-modern"

    # 3. Desktop English Tool with Child Tool active (open menu)
    Navigate-And-Wait "http://localhost:$HttpPort/saudi-iqama-calculator/dependent-fee/"
    Exec-Js @"
(() => {
    const btn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    if (btn && menu) {
        menu.classList.add('show');
        menu.style.display = 'block';
        menu.style.opacity = '1';
        menu.style.visibility = 'visible';
    }
})()
"@
    Start-Sleep -Milliseconds 300
    Capture-Screen "nav_en_tool_active.png" ".header-modern"

    # 4. Desktop Arabic Tool with Child Tool active (open menu)
    Navigate-And-Wait "http://localhost:$HttpPort/ar/saudi-iqama-calculator/dependent-fee/"
    Exec-Js @"
(() => {
    const btn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    if (btn && menu) {
        menu.classList.add('show');
        menu.style.display = 'block';
        menu.style.opacity = '1';
        menu.style.visibility = 'visible';
    }
})()
"@
    Start-Sleep -Milliseconds 300
    Capture-Screen "nav_ar_tool_active.png" ".header-modern"

    # 5. Night Mode Hub & Tool
    Navigate-And-Wait "http://localhost:$HttpPort/saudi-iqama-calculator/"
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
    Capture-Screen "nav_dark_mode_hub.png" ".header-modern"

    Navigate-And-Wait "http://localhost:$HttpPort/saudi-iqama-calculator/dependent-fee/"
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
    Capture-Screen "nav_dark_mode_tool.png" ".header-modern"

    # 6. Mobile Screenshots (390x844)
    Set-Viewport 390 844
    Navigate-And-Wait "http://localhost:$HttpPort/saudi-iqama-calculator/"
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
    Capture-Screen "nav_mobile_hub_overview.png" "#mobileNavDrawer"

    Navigate-And-Wait "http://localhost:$HttpPort/saudi-iqama-calculator/dependent-fee/"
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
    Capture-Screen "nav_mobile_tool_active.png" "#mobileNavDrawer"

    # Save full JSON results
    $allResults | ConvertTo-Json -Depth 6 | Set-Content -Path $resultsFile -Encoding UTF8
    Write-Output "`nSaved detailed results to $resultsFile"
    Write-Output "SUMMARY: Hubs: $($allResults.summary.hubPass) PASS / $($allResults.summary.hubFail) FAIL; Tools: $($allResults.summary.toolPass) PASS / $($allResults.summary.toolFail) FAIL; Duration: $($allResults.summary.durationPass) PASS / $($allResults.summary.durationFail) FAIL; Excluded: $($allResults.summary.exPass) PASS / $($allResults.summary.exFail) FAIL"

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Stop-Process -Id $server.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
