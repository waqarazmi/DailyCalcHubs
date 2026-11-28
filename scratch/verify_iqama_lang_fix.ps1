param([int]$CdpPort = 9966, [int]$LocalPort = 8089)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
$resultsFile = Join-Path $artifactDir "qa_iqama_lang_fix_results.json"

# Start local server
Write-Host "Starting local HTTP server on port $LocalPort..."
$localServerProcess = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $LocalPort" -PassThru
Start-Sleep -Seconds 2

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_iqama_qa_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 8000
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

    function Eval-Script($code) {
        $evalRes = Send-Cmd "Runtime.evaluate" @{ expression = $code; returnByValue = $true }
        if ($evalRes.result -and $evalRes.result.result -and $evalRes.result.result.value) {
            return $evalRes.result.result.value
        } elseif ($evalRes.result -and $evalRes.result.value) {
            return $evalRes.result.value
        }
        return $evalRes
    }

    $tests = @()

    # --- TEST SUITE A: English -> Arabic Direct Loads (3, 6, 9, 12) ---
    foreach ($dur in @(3, 6, 9, 12)) {
        Write-Host "Testing EN -> AR direct load with duration=$dur..."
        $url = "http://localhost:$LocalPort/saudi-iqama-calculator/?duration=$dur"
        Send-Cmd "Page.navigate" @{ url = $url } | Out-Null
        Start-Sleep -Milliseconds 600

        $res = Eval-Script @"
(() => {
    const sel = document.getElementById('iqamaDuration');
    const headerBtn = document.querySelector('.header-right-actions .lang-switch-btn');
    const drawerBtn = document.querySelector('.mobile-nav-footer .lang-switch-btn');
    const activeChip = document.querySelector('.amount-chip-btn.active');
    return {
        selectedDuration: sel ? sel.value : null,
        activeChipText: activeChip ? activeChip.innerText.trim() : null,
        headerHref: headerBtn ? headerBtn.getAttribute('href') : null,
        drawerHref: drawerBtn ? drawerBtn.getAttribute('href') : null
    };
})()
"@

        # Click the language toggle button to simulate full navigation
        Eval-Script "document.querySelector('.header-right-actions .lang-switch-btn').click();" | Out-Null
        Start-Sleep -Milliseconds 600

        $destRes = Eval-Script @"
(() => {
    const sel = document.getElementById('iqamaDuration');
    const activeChip = document.querySelector('.amount-chip-btn.active');
    return {
        currentUrl: window.location.href,
        pathname: window.location.pathname,
        search: window.location.search,
        selectedDuration: sel ? sel.value : null,
        activeChipText: activeChip ? activeChip.innerText.trim() : null
    };
})()
"@

        $tests += [PSCustomObject]@{
            Suite = "EN_to_AR_Direct"
            TargetDuration = $dur
            InitialHeaderHref = $res.headerHref
            DestUrl = $destRes.currentUrl
            DestSearch = $destRes.search
            DestSelectedDuration = $destRes.selectedDuration
            Passed = ($destRes.search -eq "?duration=$dur" -and $destRes.selectedDuration -eq "$dur")
        }
    }

    # --- TEST SUITE B: Arabic -> English Direct Loads (3, 6, 9, 12) ---
    foreach ($dur in @(3, 6, 9, 12)) {
        Write-Host "Testing AR -> EN direct load with duration=$dur..."
        $url = "http://localhost:$LocalPort/ar/saudi-iqama-calculator/?duration=$dur"
        Send-Cmd "Page.navigate" @{ url = $url } | Out-Null
        Start-Sleep -Milliseconds 600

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
        Start-Sleep -Milliseconds 600

        $destRes = Eval-Script @"
(() => {
    const sel = document.getElementById('iqamaDuration');
    return {
        currentUrl: window.location.href,
        pathname: window.location.pathname,
        search: window.location.search,
        selectedDuration: sel ? sel.value : null
    };
})()
"@

        $tests += [PSCustomObject]@{
            Suite = "AR_to_EN_Direct"
            TargetDuration = $dur
            InitialHeaderHref = $res.headerHref
            DestUrl = $destRes.currentUrl
            DestSearch = $destRes.search
            DestSelectedDuration = $destRes.selectedDuration
            Passed = ($destRes.search -eq "?duration=$dur" -and $destRes.selectedDuration -eq "$dur")
        }
    }

    # --- TEST SUITE C: Dynamic Duration Changes via Chips and Select ---
    Write-Host "Testing EN Dynamic duration chip click (base load -> click 6m -> switch to AR)..."
    Send-Cmd "Page.navigate" @{ url = "http://localhost:$LocalPort/saudi-iqama-calculator/" } | Out-Null
    Start-Sleep -Milliseconds 600

    # Click 6 Months chip
    Eval-Script @"
(() => {
    const chips = Array.from(document.querySelectorAll('.amount-chip-btn'));
    const chip6 = chips.find(c => c.innerText.includes('6 Months') || c.getAttribute('onclick').includes('(6)'));
    if (chip6) chip6.click();
})()
"@
    Start-Sleep -Milliseconds 300

    $dynState = Eval-Script @"
(() => {
    return {
        url: window.location.href,
        search: window.location.search,
        headerHref: document.querySelector('.header-right-actions .lang-switch-btn').getAttribute('href')
    };
})()
"@

    # Click language toggle
    Eval-Script "document.querySelector('.header-right-actions .lang-switch-btn').click();" | Out-Null
    Start-Sleep -Milliseconds 600

    $dynDest = Eval-Script @"
(() => {
    const sel = document.getElementById('iqamaDuration');
    return {
        url: window.location.href,
        search: window.location.search,
        selectedDuration: sel ? sel.value : null
    };
})()
"@

    $tests += [PSCustomObject]@{
        Suite = "EN_Dynamic_Chip_6m"
        TargetDuration = 6
        DynamicSearchBeforeSwitch = $dynState.search
        HeaderHrefBeforeSwitch = $dynState.headerHref
        DestUrl = $dynDest.url
        DestSelectedDuration = $dynDest.selectedDuration
        Passed = ($dynDest.search -eq "?duration=6" -and $dynDest.selectedDuration -eq "6")
    }

    Write-Host "Testing AR Dynamic duration select change (base load -> select 3m -> switch to EN)..."
    Send-Cmd "Page.navigate" @{ url = "http://localhost:$LocalPort/ar/saudi-iqama-calculator/" } | Out-Null
    Start-Sleep -Milliseconds 600

    # Change select to 3
    Eval-Script @"
(() => {
    const sel = document.getElementById('iqamaDuration');
    if (sel) {
        sel.value = '3';
        sel.dispatchEvent(new Event('change'));
    }
})()
"@
    Start-Sleep -Milliseconds 300

    $dynStateAr = Eval-Script @"
(() => {
    return {
        url: window.location.href,
        search: window.location.search,
        headerHref: document.querySelector('.header-right-actions .lang-switch-btn').getAttribute('href')
    };
})()
"@

    Eval-Script "document.querySelector('.header-right-actions .lang-switch-btn').click();" | Out-Null
    Start-Sleep -Milliseconds 600

    $dynDestAr = Eval-Script @"
(() => {
    const sel = document.getElementById('iqamaDuration');
    return {
        url: window.location.href,
        search: window.location.search,
        selectedDuration: sel ? sel.value : null
    };
})()
"@

    $tests += [PSCustomObject]@{
        Suite = "AR_Dynamic_Select_3m"
        TargetDuration = 3
        DynamicSearchBeforeSwitch = $dynStateAr.search
        HeaderHrefBeforeSwitch = $dynStateAr.headerHref
        DestUrl = $dynDestAr.url
        DestSelectedDuration = $dynDestAr.selectedDuration
        Passed = ($dynDestAr.search -eq "?duration=3" -and $dynDestAr.selectedDuration -eq "3")
    }

    # --- TEST SUITE D: Default Base Hub (No Param) & Invalid Params ---
    Write-Host "Testing Base Hub without duration param (must NOT forward any param)..."
    Send-Cmd "Page.navigate" @{ url = "http://localhost:$LocalPort/saudi-iqama-calculator/" } | Out-Null
    Start-Sleep -Milliseconds 600

    $baseState = Eval-Script @"
(() => {
    const headerBtn = document.querySelector('.header-right-actions .lang-switch-btn');
    return {
        headerHref: headerBtn ? headerBtn.getAttribute('href') : null
    };
})()
"@

    Eval-Script "document.querySelector('.header-right-actions .lang-switch-btn').click();" | Out-Null
    Start-Sleep -Milliseconds 600

    $baseDest = Eval-Script @"
(() => {
    return {
        url: window.location.href,
        pathname: window.location.pathname,
        search: window.location.search
    };
})()
"@

    $tests += [PSCustomObject]@{
        Suite = "Base_Hub_No_Param"
        TargetDuration = "none"
        InitialHeaderHref = $baseState.headerHref
        DestUrl = $baseDest.url
        DestSearch = $baseDest.search
        Passed = ($baseDest.search -eq "" -and $baseDest.pathname -eq "/ar/saudi-iqama-calculator/")
    }

    Write-Host "Testing Invalid Duration param ?duration=999 (must NOT forward param)..."
    Send-Cmd "Page.navigate" @{ url = "http://localhost:$LocalPort/saudi-iqama-calculator/?duration=999" } | Out-Null
    Start-Sleep -Milliseconds 600

    $invState = Eval-Script @"
(() => {
    const headerBtn = document.querySelector('.header-right-actions .lang-switch-btn');
    return {
        headerHref: headerBtn ? headerBtn.getAttribute('href') : null
    };
})()
"@

    Eval-Script "document.querySelector('.header-right-actions .lang-switch-btn').click();" | Out-Null
    Start-Sleep -Milliseconds 600

    $invDest = Eval-Script @"
(() => {
    return {
        url: window.location.href,
        pathname: window.location.pathname,
        search: window.location.search
    };
})()
"@

    $tests += [PSCustomObject]@{
        Suite = "Invalid_Param_999"
        TargetDuration = "invalid"
        InitialHeaderHref = $invState.headerHref
        DestUrl = $invDest.url
        DestSearch = $invDest.search
        Passed = ($invDest.search -eq "" -and $invDest.pathname -eq "/ar/saudi-iqama-calculator/")
    }

    Write-Host "Testing Unrelated param ?utm_source=test (must NOT forward param)..."
    Send-Cmd "Page.navigate" @{ url = "http://localhost:$LocalPort/saudi-iqama-calculator/?utm_source=test" } | Out-Null
    Start-Sleep -Milliseconds 600

    $unrelState = Eval-Script @"
(() => {
    const headerBtn = document.querySelector('.header-right-actions .lang-switch-btn');
    return {
        headerHref: headerBtn ? headerBtn.getAttribute('href') : null
    };
})()
"@

    Eval-Script "document.querySelector('.header-right-actions .lang-switch-btn').click();" | Out-Null
    Start-Sleep -Milliseconds 600

    $unrelDest = Eval-Script @"
(() => {
    return {
        url: window.location.href,
        pathname: window.location.pathname,
        search: window.location.search
    };
})()
"@

    $tests += [PSCustomObject]@{
        Suite = "Unrelated_Param"
        TargetDuration = "unrelated"
        InitialHeaderHref = $unrelState.headerHref
        DestUrl = $unrelDest.url
        DestSearch = $unrelDest.search
        Passed = ($unrelDest.search -eq "" -and $unrelDest.pathname -eq "/ar/saudi-iqama-calculator/")
    }

    # --- TEST SUITE E: Regression Verification ---
    Write-Host "Testing Regression: Calculation values for 3 months..."
    Send-Cmd "Page.navigate" @{ url = "http://localhost:$LocalPort/saudi-iqama-calculator/?duration=3" } | Out-Null
    Start-Sleep -Milliseconds 600

    $calcCheck = Eval-Script @"
(() => {
    const grandTotal = document.getElementById('resGrandTotal').innerText.trim();
    const jawazatFee = document.getElementById('resJawazatFee').innerText.trim();
    const maktabFee = document.getElementById('resMaktabFee').innerText.trim();
    return { grandTotal, jawazatFee, maktabFee };
})()
"@

    # Jawazat for 3 months = (650 / 12) * 3 = 162.50 SAR
    # Maktab for 3 months = 800 * 3 = 2,400.00 SAR
    # Dependents (1 default) = 400 * 3 = 1,200.00 SAR
    # Grand Total = 162.50 + 2400.00 + 1200.00 = 3,762.50 SAR
    $calcPassed = ($calcCheck.grandTotal -like "*3,762.50*")

    $tests += [PSCustomObject]@{
        Suite = "Regression_Calculation_3m"
        TargetDuration = 3
        GrandTotal = $calcCheck.grandTotal
        JawazatFee = $calcCheck.jawazatFee
        MaktabFee = $calcCheck.maktabFee
        Passed = $calcPassed
    }

    # Check Overview entries absent
    $ovCheck = Eval-Script @"
(() => {
    const desktopLinks = Array.from(document.querySelectorAll('#currentCategoryMenu .category-dropdown-link'));
    const hasOverview = desktopLinks.some(l => l.innerText.trim().toLowerCase().includes('overview') || l.innerText.trim().includes('نظرة عامة'));
    return { hasOverview };
})()
"@

    $tests += [PSCustomObject]@{
        Suite = "Regression_Overview_Absent"
        TargetDuration = "n/a"
        HasOverview = $ovCheck.hasOverview
        Passed = ($ovCheck.hasOverview -eq $false)
    }

    $tests | ConvertTo-Json -Depth 5 | Out-File -FilePath $resultsFile -Encoding UTF8
    Write-Host "All QA Tests Completed. Results saved to $resultsFile"
}
finally {
    try { $ws.Dispose() } catch {}
    try { $chromeProcess.Kill() } catch {}
    try { Stop-Process -Id $localServerProcess.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
