param([int]$HttpPort = 8089, [int]$CdpPort = 9933)
$ErrorActionPreference = "Stop"

$workspaceRoot = Split-Path -Parent $PSScriptRoot
$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
$resultsFile = Join-Path $artifactDir "qa_no_overview_results.json"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_no_ov_" + [System.Guid]::NewGuid().ToString("N"))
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
            Write-Output "Captured QA: $fileName ($(([System.IO.FileInfo]$filePath).Length) bytes)"
        }
    }

    Set-Viewport 1280 800

    $jsonPath = Join-Path $workspaceRoot "navigation-data.json"
    $rawJson = [System.IO.File]::ReadAllText($jsonPath, [System.Text.Encoding]::UTF8)
    $navData = $rawJson | ConvertFrom-Json
    $calcCategories = @($navData.categories | Where-Object { $_.key -ne "prayer" -and $_.key -ne "about" })

    $allResults = @{
        hubs = @()
        tools = @()
        duration = @()
        excluded = @()
        summary = @{
            hubPass = 0
            hubFail = 0
            toolPass = 0
            toolFail = 0
            durPass = 0
            durFail = 0
            exPass = 0
            exFail = 0
        }
    }

    Write-Output "`n======================================================="
    Write-Output ">>> 1. AUDITING ALL 12 BILINGUAL HUBS (NO OVERVIEW) <<<"
    Write-Output "======================================================="

    foreach ($cat in $calcCategories) {
        # 1. English Hub
        $enUrl = $cat.enHub
        Navigate-And-Wait ("http://localhost:$HttpPort" + $enUrl)
        $resEn = Exec-Js @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    
    // Check if any link text is Overview or contains Overview or Arabic Overview (\u0646\u0638\u0631\u0629 \u0639\u0627\u0645\u0629)
    const hasOverview = links.some(l => {
        const txt = l.textContent.trim().toLowerCase();
        return txt === 'overview' || txt === '\u0646\u0638\u0631\u0629 \u0639\u0627\u0645\u0629';
    });

    // Check mobile accordion
    const mobAcc = document.querySelector('.mobile-accordion-item[data-cat="$($cat.key)"]');
    const mobLinks = Array.from(mobAcc ? mobAcc.querySelectorAll('.mobile-acc-tool-link') : []);
    const mobHasOverview = mobLinks.some(l => {
        const txt = l.textContent.trim().toLowerCase();
        return txt === 'overview' || txt === '\u0646\u0638\u0631\u0629 \u0639\u0627\u0645\u0629';
    });

    return {
        cat: '$($cat.key)',
        lang: 'en',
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
        $allResults.hubs += $resEn
        $passEn = ($resEn.btnPresent -and $resEn.btnActive -and (-not $resEn.hasOverview) -and (-not $resEn.mobHasOverview) -and $resEn.totalLinks -gt 0)
        if ($passEn) { $allResults.summary.hubPass++ } else { $allResults.summary.hubFail++ }
        $sEn = if ($passEn) { "PASS" } else { "FAIL" }
        Write-Output "[$sEn] EN Hub $($cat.key): btnActive=$($resEn.btnActive), hasOverview=$($resEn.hasOverview), mobHasOverview=$($resEn.mobHasOverview), totalLinks=$($resEn.totalLinks), firstTool='$($resEn.firstLinkText)'"

        # 2. Arabic Hub
        $arUrl = $cat.arHub
        Navigate-And-Wait ("http://localhost:$HttpPort" + $arUrl)
        $resAr = Exec-Js @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    
    const hasOverview = links.some(l => {
        const txt = l.textContent.trim().toLowerCase();
        return txt === 'overview' || txt === '\u0646\u0638\u0631\u0629 \u0639\u0627\u0645\u0629';
    });

    const mobAcc = document.querySelector('.mobile-accordion-item[data-cat="$($cat.key)"]');
    const mobLinks = Array.from(mobAcc ? mobAcc.querySelectorAll('.mobile-acc-tool-link') : []);
    const mobHasOverview = mobLinks.some(l => {
        const txt = l.textContent.trim().toLowerCase();
        return txt === 'overview' || txt === '\u0646\u0638\u0631\u0629 \u0639\u0627\u0645\u0629';
    });

    return {
        cat: '$($cat.key)',
        lang: 'ar',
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
        $allResults.hubs += $resAr
        $passAr = ($resAr.btnPresent -and $resAr.btnActive -and (-not $resAr.hasOverview) -and (-not $resAr.mobHasOverview) -and $resAr.totalLinks -gt 0)
        if ($passAr) { $allResults.summary.hubPass++ } else { $allResults.summary.hubFail++ }
        $sAr = if ($passAr) { "PASS" } else { "FAIL" }
        Write-Output "[$sAr] AR Hub $($cat.key): btnActive=$($resAr.btnActive), hasOverview=$($resAr.hasOverview), mobHasOverview=$($resAr.mobHasOverview), totalLinks=$($resAr.totalLinks), firstTool='$($resAr.firstLinkText)'"
    }

    Write-Output "`n======================================================="
    Write-Output ">>> 2. AUDITING REPRESENTATIVE CHILD TOOLS <<<"
    Write-Output "======================================================="

    $childToolsToTest = @(
        # Iqama tools
        @{ cat = "iqama"; lang = "en"; url = "/saudi-iqama-calculator/dependent-fee/" },
        @{ cat = "iqama"; lang = "en"; url = "/saudi-iqama-calculator/family-dependent-cost/" },
        @{ cat = "iqama"; lang = "en"; url = "/saudi-iqama-calculator/maktab-amal/" },
        @{ cat = "iqama"; lang = "en"; url = "/saudi-iqama-calculator/renewal-fee/" },
        @{ cat = "iqama"; lang = "ar"; url = "/ar/saudi-iqama-calculator/dependent-fee/" },
        @{ cat = "iqama"; lang = "ar"; url = "/ar/saudi-iqama-calculator/family-dependent-cost/" },
        @{ cat = "iqama"; lang = "ar"; url = "/ar/saudi-iqama-calculator/work-permit/" },

        # Remittance tools
        @{ cat = "remittance"; lang = "en"; url = "/saudi-remittance-calculator/live-sar-exchange-rate/" },
        @{ cat = "remittance"; lang = "ar"; url = "/ar/saudi-remittance-calculator/live-sar-exchange-rate/" },

        # Salary tools
        @{ cat = "salary"; lang = "en"; url = "/saudi-salary-calculator/eosb/" },
        @{ cat = "salary"; lang = "ar"; url = "/ar/saudi-salary-calculator/eosb/" },

        # Everyday tools
        @{ cat = "everyday"; lang = "en"; url = "/everyday-smart-calculator/age-calculator/" },
        @{ cat = "everyday"; lang = "ar"; url = "/ar/everyday-smart-calculator/age-calculator/" },

        # SIP tools
        @{ cat = "sip"; lang = "en"; url = "/shariah-sip-calculator/sip-calculator/" },
        @{ cat = "sip"; lang = "ar"; url = "/ar/shariah-sip-calculator/sip-calculator/" },

        # Travel tools
        @{ cat = "travel"; lang = "en"; url = "/travel-booking-calculator/flight-cost/" },
        @{ cat = "travel"; lang = "ar"; url = "/ar/travel-booking-calculator/flight-cost/" }
    )

    foreach ($t in $childToolsToTest) {
        Navigate-And-Wait ("http://localhost:$HttpPort" + $t.url)
        $resTool = Exec-Js @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    
    const hasOverview = links.some(l => {
        const txt = l.textContent.trim().toLowerCase();
        return txt === 'overview' || txt === '\u0646\u0638\u0631\u0629 \u0639\u0627\u0645\u0629';
    });
    const activeLinks = links.filter(l => l.classList.contains('active'));

    const mobAcc = document.querySelector('.mobile-accordion-item[data-cat="$($t.cat)"]');
    const mobLinks = Array.from(mobAcc ? mobAcc.querySelectorAll('.mobile-acc-tool-link') : []);
    const mobHasOverview = mobLinks.some(l => {
        const txt = l.textContent.trim().toLowerCase();
        return txt === 'overview' || txt === '\u0646\u0638\u0631\u0629 \u0639\u0627\u0645\u0629';
    });
    const mobActiveLinks = mobLinks.filter(l => l.classList.contains('active'));

    return {
        url: window.location.pathname,
        btnActive: catBtn ? catBtn.classList.contains('active') : false,
        hasOverview: hasOverview,
        mobHasOverview: mobHasOverview,
        activeLinksCount: activeLinks.length,
        activeLinkText: activeLinks.length > 0 ? activeLinks[0].textContent.trim() : null,
        activeLinkHref: activeLinks.length > 0 ? activeLinks[0].getAttribute('href') : null,
        mobActiveCount: mobActiveLinks.length,
        mobActiveText: mobActiveLinks.length > 0 ? mobActiveLinks[0].textContent.trim() : null
    };
})()
"@
        $allResults.tools += $resTool
        $passTool = ($resTool.btnActive -and (-not $resTool.hasOverview) -and (-not $resTool.mobHasOverview) -and $resTool.activeLinksCount -eq 1 -and $resTool.mobActiveCount -eq 1)
        if ($passTool) { $allResults.summary.toolPass++ } else { $allResults.summary.toolFail++ }
        $sTool = if ($passTool) { "PASS" } else { "FAIL" }
        Write-Output "[$sTool] $($t.lang) $($t.url) -> activeText='$($resTool.activeLinkText)', hasOverview=$($resTool.hasOverview), activeCount=$($resTool.activeLinksCount)"
    }

    Write-Output "`n======================================================="
    Write-Output ">>> 3. IQAMA DURATION TAB SYNCHRONIZATION <<<"
    Write-Output "======================================================="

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
    return {
        activeLinksCount: activeLinks.length,
        activeLinkText: activeLinks.length > 0 ? activeLinks[0].textContent.trim() : null,
        activeLinkHref: activeLinks.length > 0 ? activeLinks[0].getAttribute('href') : null
    };
})()
"@
        $resDur = Exec-Js $syncCheckJs
        $allResults.duration += $resDur
        $match = ($resDur.activeLinkHref -like "*$($d.expectedMatch)*")
        $passDur = ($clicked -and $resDur.activeLinksCount -eq 1 -and $match)
        if ($passDur) { $allResults.summary.durPass++ } else { $allResults.summary.durFail++ }
        $sDur = if ($passDur) { "PASS" } else { "FAIL" }
        Write-Output "[$sDur] Click '$($d.label)': activeLinkText='$($resDur.activeLinkText)', activeHref='$($resDur.activeLinkHref)'"
    }

    # Arabic duration test
    Navigate-And-Wait "http://localhost:$HttpPort/ar/saudi-iqama-calculator/"
    Exec-Js @"
(() => {
    const btns = Array.from(document.querySelectorAll('.amount-chip-btn'));
    const btn3 = btns.find(b => b.textContent.includes('3'));
    if (btn3) btn3.click();
})()
"@
    Start-Sleep -Milliseconds 250
    $arSyncRes = Exec-Js @"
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
    $passArDur = ($arSyncRes.activeLinksCount -eq 1 -and $arSyncRes.activeLinkHref -like "*duration=3*")
    $sArDur = if ($passArDur) { "PASS" } else { "FAIL" }
    Write-Output "[$sArDur] AR Click '3 months': activeLinkText='$($arSyncRes.activeLinkText)', activeHref='$($arSyncRes.activeLinkHref)'"

    Write-Output "`n======================================================="
    Write-Output ">>> 4. EXCLUDED PAGES <<<"
    Write-Output "======================================================="

    foreach ($ex in @("/", "/ar/", "/prayer-times/", "/about/", "/contact/", "/privacy-policy/")) {
        Navigate-And-Wait ("http://localhost:$HttpPort" + $ex)
        $exCheck = Exec-Js @"
(() => {
    const catDropdown = document.getElementById('currentCategoryDropdown');
    return {
        url: window.location.pathname,
        hasDropdown: !!catDropdown
    };
})()
"@
        $allResults.excluded += $exCheck
        $passEx = (-not $exCheck.hasDropdown)
        if ($passEx) { $allResults.summary.exPass++ } else { $allResults.summary.exFail++ }
        $sEx = if ($passEx) { "PASS" } else { "FAIL" }
        Write-Output "[$sEx] Excluded page $ex -> hasDropdown=$($exCheck.hasDropdown)"
    }

    Write-Output "`n======================================================="
    Write-Output ">>> 5. CAPTURING EVIDENCE SCREENSHOTS <<<"
    Write-Output "======================================================="

    Set-Viewport 1280 800

    # Desktop EN Hub (open menu - showing genuine tools only, no overview)
    Navigate-And-Wait "http://localhost:$HttpPort/saudi-iqama-calculator/"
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
    Capture-Screen "qa_no_ov_en_hub.png" ".header-modern"

    # Desktop AR Hub (open menu - showing genuine tools only, no overview)
    Navigate-And-Wait "http://localhost:$HttpPort/ar/saudi-iqama-calculator/"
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
    Capture-Screen "qa_no_ov_ar_hub.png" ".header-modern"

    # Desktop EN Child Tool (open menu - showing child tool active)
    Navigate-And-Wait "http://localhost:$HttpPort/saudi-iqama-calculator/dependent-fee/"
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
    Capture-Screen "qa_no_ov_en_tool.png" ".header-modern"

    # Mobile Drawer EN Hub
    Set-Viewport 390 844
    Navigate-And-Wait "http://localhost:$HttpPort/saudi-iqama-calculator/"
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
    Capture-Screen "qa_no_ov_mobile_hub.png" "#mobileNavDrawer"

    $allResults | ConvertTo-Json -Depth 5 | Set-Content -Path $resultsFile -Encoding UTF8
    Write-Output "`nSaved QA results to $resultsFile"
    Write-Output "SUMMARY: Hubs: $($allResults.summary.hubPass) PASS / $($allResults.summary.hubFail) FAIL; Tools: $($allResults.summary.toolPass) PASS / $($allResults.summary.toolFail) FAIL; Duration: $($allResults.summary.durPass) PASS / $($allResults.summary.durFail) FAIL; Excluded: $($allResults.summary.exPass) PASS / $($allResults.summary.exFail) FAIL"

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Stop-Process -Id $server.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
