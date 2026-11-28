param([int]$CdpPort = 9988)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
$resultsFile = Join-Path $artifactDir "live_production_iqama_lang_results.json"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_live_iqama_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 12000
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
    Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 1280; height = 850; deviceScaleFactor = 1; mobile = $false } | Out-Null

    function Eval-Script($code) {
        $evalRes = Send-Cmd "Runtime.evaluate" @{ expression = $code; returnByValue = $true }
        if ($evalRes.result -and $evalRes.result.result -and $evalRes.result.result.value) {
            return $evalRes.result.result.value
        } elseif ($evalRes.result -and $evalRes.result.value) {
            return $evalRes.result.value
        }
        return $evalRes
    }

    function Wait-Until-Settled($expectedPattern, $maxAttempts = 25) {
        for ($w = 0; $w -lt $maxAttempts; $w++) {
            Start-Sleep -Milliseconds 400
            $state = Eval-Script @"
(() => {
    return {
        ready: document.readyState,
        url: window.location.href,
        search: window.location.search,
        sel: document.getElementById('iqamaDuration') ? document.getElementById('iqamaDuration').value : null,
        total: document.getElementById('resGrandTotal') ? document.getElementById('resGrandTotal').innerText.trim() : null
    };
})()
"@
            if ($state.url -like "*$expectedPattern*" -and $state.ready -eq "complete" -and $state.sel) {
                return $state
            }
        }
        return $state
    }

    $liveTests = @()

    # --- LIVE TEST 1: EN -> AR for all 4 durations ---
    foreach ($dur in @(3, 6, 9, 12)) {
        Write-Host "Live Testing EN -> AR direct load with duration=$dur..."
        $url = "https://dailycalchubs.com/saudi-iqama-calculator/?duration=$dur"
        Send-Cmd "Page.navigate" @{ url = $url } | Out-Null
        Start-Sleep -Milliseconds 1200

        $res = Eval-Script @"
(() => {
    const sel = document.getElementById('iqamaDuration');
    const headerBtn = document.querySelector('.header-right-actions .lang-switch-btn');
    return {
        selectedDuration: sel ? sel.value : null,
        headerHref: headerBtn ? headerBtn.getAttribute('href') : null
    };
})()
"@

        Eval-Script "document.querySelector('.header-right-actions .lang-switch-btn').click();" | Out-Null
        $destRes = Wait-Until-Settled "/ar/saudi-iqama-calculator/?duration=$dur"

        $ssPath = Join-Path $artifactDir "live_prod_iqama_en_to_ar_${dur}m.png"
        $ssRes = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
        if ($ssRes.result -and $ssRes.result.data) {
            [System.IO.File]::WriteAllBytes($ssPath, [System.Convert]::FromBase64String($ssRes.result.data))
        }

        $liveTests += [PSCustomObject]@{
            Suite = "Live_EN_to_AR"
            TargetDuration = $dur
            InitialHeaderHref = $res.headerHref
            DestUrl = $destRes.url
            DestSearch = $destRes.search
            DestSelectedDuration = $destRes.sel
            DestGrandTotal = $destRes.total
            Passed = ($destRes.search -eq "?duration=$dur" -and $destRes.sel -eq "$dur")
        }
    }

    # --- LIVE TEST 2: AR -> EN for all 4 durations ---
    foreach ($dur in @(3, 6, 9, 12)) {
        Write-Host "Live Testing AR -> EN direct load with duration=$dur..."
        $url = "https://dailycalchubs.com/ar/saudi-iqama-calculator/?duration=$dur"
        Send-Cmd "Page.navigate" @{ url = $url } | Out-Null
        Start-Sleep -Milliseconds 1200

        $res = Eval-Script @"
(() => {
    const sel = document.getElementById('iqamaDuration');
    const headerBtn = document.querySelector('.header-right-actions .lang-switch-btn');
    return {
        selectedDuration: sel ? sel.value : null,
        headerHref: headerBtn ? headerBtn.getAttribute('href') : null
    };
})()
"@

        Eval-Script "document.querySelector('.header-right-actions .lang-switch-btn').click();" | Out-Null
        $destRes = Wait-Until-Settled "/saudi-iqama-calculator/?duration=$dur"

        $ssPath = Join-Path $artifactDir "live_prod_iqama_ar_to_en_${dur}m.png"
        $ssRes = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
        if ($ssRes.result -and $ssRes.result.data) {
            [System.IO.File]::WriteAllBytes($ssPath, [System.Convert]::FromBase64String($ssRes.result.data))
        }

        $liveTests += [PSCustomObject]@{
            Suite = "Live_AR_to_EN"
            TargetDuration = $dur
            InitialHeaderHref = $res.headerHref
            DestUrl = $destRes.url
            DestSearch = $destRes.search
            DestSelectedDuration = $destRes.sel
            DestGrandTotal = $destRes.total
            Passed = ($destRes.search -eq "?duration=$dur" -and $destRes.sel -eq "$dur")
        }
    }

    # --- LIVE TEST 3: Dynamic Duration Selection on Live Site ---
    Write-Host "Live Testing Dynamic chip click on base Hub (click 9m -> switch to AR)..."
    Send-Cmd "Page.navigate" @{ url = "https://dailycalchubs.com/saudi-iqama-calculator/" } | Out-Null
    Start-Sleep -Milliseconds 1200

    Eval-Script @"
(() => {
    const chips = Array.from(document.querySelectorAll('.amount-chip-btn'));
    const chip9 = chips.find(c => c.innerText.includes('9 Months') || c.getAttribute('onclick').includes('(9)'));
    if (chip9) chip9.click();
})()
"@
    Start-Sleep -Milliseconds 400

    $dynState = Eval-Script @"
(() => {
    return {
        url: window.location.href,
        search: window.location.search,
        headerHref: document.querySelector('.header-right-actions .lang-switch-btn').getAttribute('href')
    };
})()
"@

    Eval-Script "document.querySelector('.header-right-actions .lang-switch-btn').click();" | Out-Null
    $dynDest = Wait-Until-Settled "/ar/saudi-iqama-calculator/?duration=9"

    $ssPath = Join-Path $artifactDir "live_prod_iqama_dyn_9m_ar.png"
    $ssRes = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    if ($ssRes.result -and $ssRes.result.data) {
        [System.IO.File]::WriteAllBytes($ssPath, [System.Convert]::FromBase64String($ssRes.result.data))
    }

    $liveTests += [PSCustomObject]@{
        Suite = "Live_Dynamic_Chip_9m"
        TargetDuration = 9
        DynamicSearchBeforeSwitch = $dynState.search
        HeaderHrefBeforeSwitch = $dynState.headerHref
        DestUrl = $dynDest.url
        DestSelectedDuration = $dynDest.sel
        DestGrandTotal = $dynDest.total
        Passed = ($dynDest.search -eq "?duration=9" -and $dynDest.sel -eq "9")
    }

    # --- LIVE TEST 4: Base Hub (No Param) on Live Site ---
    Write-Host "Live Testing Base Hub without duration param (must NOT forward any param)..."
    Send-Cmd "Page.navigate" @{ url = "https://dailycalchubs.com/saudi-iqama-calculator/" } | Out-Null
    Start-Sleep -Milliseconds 1200

    Eval-Script "document.querySelector('.header-right-actions .lang-switch-btn').click();" | Out-Null
    $baseDest = Wait-Until-Settled "/ar/saudi-iqama-calculator/"

    $liveTests += [PSCustomObject]@{
        Suite = "Live_Base_Hub_No_Param"
        TargetDuration = "none"
        DestUrl = $baseDest.url
        DestSearch = $baseDest.search
        Passed = ($baseDest.search -eq "" -and $baseDest.url -like "*dailycalchubs.com/ar/saudi-iqama-calculator/")
    }

    # --- LIVE TEST 5: Category Navigation & Overview Check on Live Site ---
    Write-Host "Live Testing Navigation & Overview absence..."
    $navCheck = Eval-Script @"
(() => {
    const links = Array.from(document.querySelectorAll('#currentCategoryMenu .category-dropdown-link'));
    const hasOverview = links.some(l => l.innerText.trim().toLowerCase().includes('overview') || l.innerText.trim().includes('نظرة عامة'));
    const catBtn = document.getElementById('currentCategoryDropdown') || document.querySelector('.current-category-btn');
    return {
        hasOverview: hasOverview,
        catBtnExists: !!catBtn,
        catBtnText: catBtn ? catBtn.innerText.trim() : null
    };
})()
"@

    $liveTests += [PSCustomObject]@{
        Suite = "Live_Navigation_Check"
        TargetDuration = "n/a"
        HasOverview = $navCheck.hasOverview
        CatBtnExists = $navCheck.catBtnExists
        CatBtnText = $navCheck.catBtnText
        Passed = ($navCheck.hasOverview -eq $false -and $navCheck.catBtnExists -eq $true)
    }

    $liveTests | ConvertTo-Json -Depth 5 | Out-File -FilePath $resultsFile -Encoding UTF8
    Write-Host "Live Production Verification Completed. Results saved to $resultsFile"
}
finally {
    try { $ws.Dispose() } catch {}
    try { $chromeProcess.Kill() } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
