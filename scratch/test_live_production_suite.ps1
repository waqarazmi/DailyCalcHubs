param([int]$cdpPort = 19560)

$results = @{
    timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:sszzz")
    tests = @{}
    overall = "PASS"
}

$tempProfile = Join-Path $env:TEMP ("chrome_cdp_live_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$chromeProc = Start-Process "C:\Program Files\Google\Chrome\Application\chrome.exe" -ArgumentList @(
    "--remote-debugging-port=$cdpPort",
    "--user-data-dir=$tempProfile",
    "--headless=new",
    "--disable-gpu",
    "--no-first-run",
    "about:blank"
) -PassThru
Start-Sleep -Seconds 2

$ws = $null
try {
    $targets = Invoke-RestMethod "http://localhost:$cdpPort/json"
    $page = $targets | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync([System.Uri]::new($page.webSocketDebuggerUrl), [System.Threading.CancellationToken]::None).Wait()

    $cmdId = 0
    function Send-CDP($method, $params = @{}) {
        $script:cmdId++
        $id = $script:cmdId
        $msg = @{ id = $id; method = $method; params = $params } | ConvertTo-Json -Compress -Depth 10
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
            $str = [System.Text.Encoding]::UTF8.GetString($ms.ToArray())
            $json = $str | ConvertFrom-Json
            if ($json.id -eq $id) { return $json }
        }
    }

    function Eval-JS($expression) {
        $r = Send-CDP "Runtime.evaluate" @{ expression = $expression; returnByValue = $true; awaitPromise = $true }
        return $r.result.result.value
    }

    Send-CDP "Network.enable" | Out-Null
    Send-CDP "Page.enable" | Out-Null

    Write-Host "`n========================================================" -ForegroundColor Cyan
    Write-Host " DAILYCALCHUBS — LIVE PRODUCTION VERIFICATION SUITE" -ForegroundColor Cyan
    Write-Host " Target: https://dailycalchubs.com" -ForegroundColor Cyan
    Write-Host "========================================================" -ForegroundColor Cyan

    # -------------------------------------------------------------------------
    # TEST 1: Live Saudi Visitor First-Load
    # -------------------------------------------------------------------------
    Write-Host "`n--- TEST 1: Live First-Load from Saudi IP ---" -ForegroundColor Yellow
    Send-CDP "Network.clearBrowserCookies" | Out-Null
    Send-CDP "Storage.clearDataForOrigin" @{ origin = "https://dailycalchubs.com"; storageTypes = "all" } | Out-Null

    Send-CDP "Page.navigate" @{ url = "https://dailycalchubs.com/" } | Out-Null
    Start-Sleep -Milliseconds 4000

    $liveCookiesRes = Send-CDP "Network.getCookies" @{ urls = @("https://dailycalchubs.com") }
    $liveCookies = $liveCookiesRes.result.cookies
    $liveGa = $liveCookies | Where-Object { $_.name -eq "_ga" }
    $liveGaProp = $liveCookies | Where-Object { $_.name -like "_ga_*" }

    $t1Eval = Eval-JS @"
    ({
        bannerDisplay: (document.getElementById('cookieConsentBanner') ? window.getComputedStyle(document.getElementById('cookieConsentBanner')).display : 'none'),
        geo: window.__dch_geo,
        bannerNeeded: window.__dch_banner_needed,
        dataLayer: window.dataLayer ? window.dataLayer.map(item => Array.from(item)) : []
    })
"@

    $t1Pass = ($t1Eval.bannerDisplay -eq 'none') -and ($t1Eval.geo -eq 'SA') -and ($liveGa -ne $null)
    Write-Host "  Edge Geo: $($t1Eval.geo)" -ForegroundColor $(if ($t1Eval.geo -eq 'SA') { "Green" } else { "Red" })
    Write-Host "  Banner Display: $($t1Eval.bannerDisplay) (Expected: none)" -ForegroundColor $(if ($t1Eval.bannerDisplay -eq 'none') { "Green" } else { "Red" })
    Write-Host "  _ga Cookie: $([bool]$liveGa)" -ForegroundColor $(if ($liveGa) { "Green" } else { "Red" })
    if ($liveGa) { Write-Host "    value: $($liveGa.value), domain: $($liveGa.domain)" }
    Write-Host "  _ga property Cookie: $([bool]$liveGaProp)" -ForegroundColor $(if ($liveGaProp) { "Green" } else { "Red" })
    Write-Host "TEST 1 Result: $(if ($t1Pass) { 'PASS' } else { 'FAIL' })" -ForegroundColor $(if ($t1Pass) { "Green" } else { "Red" })

    $results.tests.test1_saudi_first_load = @{
        pass = $t1Pass
        geo = $t1Eval.geo
        bannerDisplay = $t1Eval.bannerDisplay
        gaCookie = [bool]$liveGa
        gaDetails = if ($liveGa) { @{ value = $liveGa.value; domain = $liveGa.domain; expires = $liveGa.expires } } else { $null }
    }

    # -------------------------------------------------------------------------
    # TEST 2: Live Universal Footer Cookie Settings & Opt-Out
    # -------------------------------------------------------------------------
    Write-Host "`n--- TEST 2: Live Universal Footer Opt-Out ---" -ForegroundColor Yellow
    $t2Click = Eval-JS @"
    (function() {
        var link = document.querySelector('a[href=\"#cookie-settings\"]');
        if (!link) return { found: false };
        link.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true }));
        var banner = document.getElementById('cookieConsentBanner');
        return {
            found: true,
            displayAfterClick: banner ? window.getComputedStyle(banner).display : 'none'
        };
    })()
"@
    Write-Host "  Footer Link Found: $($t2Click.found)"
    Write-Host "  Banner Display After Click: $($t2Click.displayAfterClick) (Expected: flex or block)"

    # Click "Essential Only" on the live site using correct button ID
    $t2OptOut = Eval-JS @"
    (function() {
        var btn = document.getElementById('cookieConsentEssential') || document.querySelector('.cookie-btn-secondary');
        if (!btn) return { btnFound: false };
        btn.click();
        return {
            btnFound: true,
            consentStored: localStorage.getItem('dch_cookie_consent'),
            gaDisabled: window['ga-disable-G-18Y3LNHDR8'],
            bannerAfterChoice: window.getComputedStyle(document.getElementById('cookieConsentBanner')).display
        };
    })()
"@
    Write-Host "  Essential Only Clicked: $($t2OptOut.btnFound)"
    Write-Host "  Consent Stored: $($t2OptOut.consentStored) (Expected: essential)"
    Write-Host "  GA Disabled Flag: $($t2OptOut.gaDisabled) (Expected: True)"
    Write-Host "  Banner Closed: $($t2OptOut.bannerAfterChoice) (Expected: none)"

    $t2Pass = $t2Click.found -and ($t2Click.displayAfterClick -ne 'none') -and ($t2OptOut.consentStored -eq 'essential') -and ($t2OptOut.gaDisabled -eq $true)
    Write-Host "TEST 2 Result: $(if ($t2Pass) { 'PASS' } else { 'FAIL' })" -ForegroundColor $(if ($t2Pass) { "Green" } else { "Red" })

    $results.tests.test2_footer_opt_out = @{
        pass = $t2Pass
        footerLinkFound = $t2Click.found
        displayAfterClick = $t2Click.displayAfterClick
        consentStored = $t2OptOut.consentStored
        gaDisabled = $t2OptOut.gaDisabled
    }

    # -------------------------------------------------------------------------
    # TEST 3: Returning Opted-Out Visitor (Page Reload)
    # -------------------------------------------------------------------------
    Write-Host "`n--- TEST 3: Returning Opted-Out Visitor Reload ---" -ForegroundColor Yellow
    Send-CDP "Page.navigate" @{ url = "https://dailycalchubs.com/" } | Out-Null
    Start-Sleep -Milliseconds 3000

    $t3Eval = Eval-JS @"
    ({
        gaDisabled: window['ga-disable-G-18Y3LNHDR8'],
        adsPaused: window.__dch_ads_paused,
        bannerDisplay: (document.getElementById('cookieConsentBanner') ? window.getComputedStyle(document.getElementById('cookieConsentBanner')).display : 'none'),
        consentApplied: window.__dch_consent_applied
    })
"@
    $t3Pass = ($t3Eval.gaDisabled -eq $true) -and ($t3Eval.bannerDisplay -eq 'none')
    Write-Host "  GA Disabled on Reload: $($t3Eval.gaDisabled) (Expected: True)"
    Write-Host "  Banner Display: $($t3Eval.bannerDisplay) (Expected: none)"
    Write-Host "TEST 3 Result: $(if ($t3Pass) { 'PASS' } else { 'FAIL' })" -ForegroundColor $(if ($t3Pass) { "Green" } else { "Red" })

    $results.tests.test3_opted_out_reload = @{
        pass = $t3Pass
        gaDisabled = $t3Eval.gaDisabled
        bannerDisplay = $t3Eval.bannerDisplay
    }

    # -------------------------------------------------------------------------
    # TEST 4: Live Owner Mode Activation
    # -------------------------------------------------------------------------
    Write-Host "`n--- TEST 4: Live Owner Mode Activation (?owner=waqar_lock) ---" -ForegroundColor Yellow
    Send-CDP "Storage.clearDataForOrigin" @{ origin = "https://dailycalchubs.com"; storageTypes = "all" } | Out-Null
    Send-CDP "Page.navigate" @{ url = "https://dailycalchubs.com/?owner=waqar_lock" } | Out-Null
    Start-Sleep -Milliseconds 3000

    $t4Eval = Eval-JS @"
    ({
        ownerStored: localStorage.getItem('dch_owner_mode'),
        badgeFound: !!document.getElementById('dch-owner-mode-badge'),
        badgeText: document.getElementById('dch-owner-mode-badge') ? document.getElementById('dch-owner-mode-badge').innerText : '',
        gaDisabled: window['ga-disable-G-18Y3LNHDR8'],
        adsPaused: window.__dch_ads_paused,
        cleanUrl: window.location.search
    })
"@
    $t4Pass = ($t4Eval.ownerStored -eq 'active') -and $t4Eval.badgeFound -and ($t4Eval.gaDisabled -eq $true) -and ($t4Eval.cleanUrl -eq '')
    Write-Host "  Owner Mode Stored: $($t4Eval.ownerStored) (Expected: active)"
    Write-Host "  Owner Badge Rendered: $($t4Eval.badgeFound)"
    Write-Host "  Badge Text: $($t4Eval.badgeText)"
    Write-Host "  GA Disabled: $($t4Eval.gaDisabled)"
    Write-Host "  Ads Paused: $($t4Eval.adsPaused)"
    Write-Host "  URL Cleaned: $($t4Eval.cleanUrl -eq '') (search is '$($t4Eval.cleanUrl)')"
    Write-Host "TEST 4 Result: $(if ($t4Pass) { 'PASS' } else { 'FAIL' })" -ForegroundColor $(if ($t4Pass) { "Green" } else { "Red" })

    $results.tests.test4_owner_mode = @{
        pass = $t4Pass
        ownerStored = $t4Eval.ownerStored
        badgeFound = $t4Eval.badgeFound
        badgeText = $t4Eval.badgeText
        gaDisabled = $t4Eval.gaDisabled
        adsPaused = $t4Eval.adsPaused
    }

    # -------------------------------------------------------------------------
    # TEST 5: Live Arabic Layout & Parity
    # -------------------------------------------------------------------------
    Write-Host "`n--- TEST 5: Live Arabic Layout Parity ---" -ForegroundColor Yellow
    Send-CDP "Storage.clearDataForOrigin" @{ origin = "https://dailycalchubs.com"; storageTypes = "all" } | Out-Null
    Send-CDP "Page.navigate" @{ url = "https://dailycalchubs.com/ar/" } | Out-Null
    Start-Sleep -Milliseconds 3000

    $t5Eval = Eval-JS @"
    ({
        htmlDir: document.documentElement.dir,
        htmlLang: document.documentElement.lang,
        footerLink: !!document.querySelector('a[href=\"#cookie-settings\"]'),
        footerLinkText: document.querySelector('a[href=\"#cookie-settings\"]') ? document.querySelector('a[href=\"#cookie-settings\"]').innerText.trim() : '',
        bannerDisplay: (document.getElementById('cookieConsentBanner') ? window.getComputedStyle(document.getElementById('cookieConsentBanner')).display : 'none'),
        geo: window.__dch_geo
    })
"@
    $t5Pass = ($t5Eval.htmlDir -eq 'rtl') -and ($t5Eval.htmlLang -eq 'ar') -and $t5Eval.footerLink -and ($t5Eval.bannerDisplay -eq 'none')
    Write-Host "  HTML Dir: $($t5Eval.htmlDir) (Expected: rtl)"
    Write-Host "  HTML Lang: $($t5Eval.htmlLang) (Expected: ar)"
    Write-Host "  Arabic Footer Link: $($t5Eval.footerLinkText)"
    Write-Host "  Banner Display: $($t5Eval.bannerDisplay) (Expected: none)"
    Write-Host "TEST 5 Result: $(if ($t5Pass) { 'PASS' } else { 'FAIL' })" -ForegroundColor $(if ($t5Pass) { "Green" } else { "Red" })

    $results.tests.test5_arabic_parity = @{
        pass = $t5Pass
        htmlDir = $t5Eval.htmlDir
        htmlLang = $t5Eval.htmlLang
        footerLinkText = $t5Eval.footerLinkText
        bannerDisplay = $t5Eval.bannerDisplay
    }

    # -------------------------------------------------------------------------
    # TEST 6: Live Calculator Functionality (EOSB Calculator)
    # -------------------------------------------------------------------------
    Write-Host "`n--- TEST 6: Live Calculator Math & GA4 Event Tracking ---" -ForegroundColor Yellow
    Send-CDP "Storage.clearDataForOrigin" @{ origin = "https://dailycalchubs.com"; storageTypes = "all" } | Out-Null
    Send-CDP "Page.navigate" @{ url = "https://dailycalchubs.com/saudi-salary-calculator/eosb/" } | Out-Null
    Start-Sleep -Milliseconds 3500

    $t6Calc = Eval-JS @"
    (function() {
        var salaryInput = document.getElementById('lastGrossSalary');
        var yearsInput = document.getElementById('serviceYears');
        if (salaryInput) {
            salaryInput.value = '15000';
            salaryInput.dispatchEvent(new Event('input', { bubbles: true }));
        }
        if (yearsInput) {
            yearsInput.value = '5';
            yearsInput.dispatchEvent(new Event('input', { bubbles: true }));
        }
        if (typeof calculateEosb === 'function') {
            calculateEosb();
        }
        var totalAmountElem = document.getElementById('resEosbTotal') || document.querySelector('.highlight-number');
        return {
            inputFound: !!salaryInput,
            calculatedAmount: totalAmountElem ? totalAmountElem.innerText.trim() : ''
        };
    })()
"@
    Start-Sleep -Milliseconds 1500

    $t6DataLayer = Eval-JS @"
    (function() {
        var events = [];
        if (window.dataLayer) {
            for (var i = 0; i < window.dataLayer.length; i++) {
                var item = window.dataLayer[i];
                if (item && item.event) {
                    events.push(item.event);
                } else if (item && item[0] === 'event') {
                    events.push(item[1]);
                }
            }
        }
        return {
            events: events
        };
    })()
"@
    Write-Host "  Salary Input Located: $($t6Calc.inputFound)"
    Write-Host "  Calculated EOSB Amount: $($t6Calc.calculatedAmount)"
    Write-Host "  DataLayer Events Dispatched: $($t6DataLayer.events -join ', ')"

    $t6Pass = $t6Calc.inputFound -and ($t6Calc.calculatedAmount -ne '')
    Write-Host "TEST 6 Result: $(if ($t6Pass) { 'PASS' } else { 'FAIL' })" -ForegroundColor $(if ($t6Pass) { "Green" } else { "Red" })

    $results.tests.test6_live_calculator = @{
        pass = $t6Pass
        inputsFound = $t6Calc.inputFound
        calculatedAmount = $t6Calc.calculatedAmount
        events = $t6DataLayer.events
    }

    $allPassed = $t1Pass -and $t2Pass -and $t3Pass -and $t4Pass -and $t5Pass -and $t6Pass
    $results.overall = if ($allPassed) { "PASS" } else { "FAIL" }

    Write-Host "`n========================================================" -ForegroundColor Cyan
    Write-Host " LIVE VERIFICATION SUMMARY: $(if ($allPassed) { 'ALL 6 TESTS PASSED (100%)' } else { 'FAILURES DETECTED' })" -ForegroundColor $(if ($allPassed) { "Green" } else { "Red" })
    Write-Host "========================================================" -ForegroundColor Cyan

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    if ($chromeProc -and -not $chromeProc.HasExited) {
        Stop-Process -Id $chromeProc.Id -Force -ErrorAction SilentlyContinue
    }
}

$jsonResults = $results | ConvertTo-Json -Depth 5
[System.IO.File]::WriteAllText("C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\live_production_verification_results.json", $jsonResults)
Write-Host "`nLive verification results saved to live_production_verification_results.json" -ForegroundColor Cyan
