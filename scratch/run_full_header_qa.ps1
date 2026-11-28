param(
    [int]$HttpPort = 8089,
    [int]$CdpPort = 9895,
    [string]$ArtifactsDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
)

$ErrorActionPreference = "Stop"

# 1. Kill existing instances
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}
try { Get-Process -Name "powershell" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*http_server.ps1*" } | Stop-Process -Force } catch {}

# 2. Start local HTTP server
$serverProcess = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

# 3. Launch Chrome
$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_local_qa_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$chromeProcess = Start-Process -FilePath $chromePath -ArgumentList @(
    "--remote-debugging-port=$CdpPort",
    "--user-data-dir=$tempProfile",
    "--no-first-run",
    "--no-default-browser-check",
    "--disable-background-networking",
    "--disable-sync",
    "--disable-translate",
    "--window-size=1280,900",
    "--headless=new",
    "about:blank"
) -PassThru

Start-Sleep -Seconds 2

$script:cmdId = 100

function Send-Cmd($ws, $method, $params = @{}) {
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
        $respStr = [System.Text.Encoding]::UTF8.GetString($ms.ToArray())
        $json = $respStr | ConvertFrom-Json
        if ($json.id -eq $id) {
            return $json
        }
    }
}

try {
    $versionInfo = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json/version"
    $wsUri = [Uri]$versionInfo.webSocketDebuggerUrl
    $ws = New-Object System.Net.WebSockets.ClientWebSocket
    $ws.ConnectAsync($wsUri, [System.Threading.CancellationToken]::None).Wait()

    $createTargetResp = Send-Cmd $ws "Target.createTarget" @{ url = "about:blank" }
    $pageTargetId = $createTargetResp.result.targetId

    $attachResp = Send-Cmd $ws "Target.attachToTarget" @{ targetId = $pageTargetId; flatten = $true }
    $sessionId = $attachResp.result.sessionId

    function Send-PageCmd($method, $params = @{}) {
        $script:cmdId++
        $id = $script:cmdId
        $msg = @{ id = $id; sessionId = $sessionId; method = $method; params = $params } | ConvertTo-Json -Compress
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
            $respStr = [System.Text.Encoding]::UTF8.GetString($ms.ToArray())
            $json = $respStr | ConvertFrom-Json
            if ($json.id -eq $id) {
                return $json
            }
        }
    }

    Send-PageCmd "Page.enable" | Out-Null
    Send-PageCmd "Runtime.enable" | Out-Null
    Send-PageCmd "DOM.enable" | Out-Null
    Send-PageCmd "CSS.enable" | Out-Null
    Send-PageCmd "Emulation.setDeviceMetricsOverride" @{ width = 1280; height = 900; deviceScaleFactor = 1; mobile = $false } | Out-Null

    function Capture-HeaderShot($filename) {
        $clip = @{ x = 0; y = 0; width = 1280; height = 240; scale = 1 }
        $shot = Send-PageCmd "Page.captureScreenshot" @{ format = "png"; clip = $clip }
        $bytes = [System.Convert]::FromBase64String($shot.result.data)
        $path = Join-Path $ArtifactsDir $filename
        [System.IO.File]::WriteAllBytes($path, $bytes)
        Write-Host "  [Screenshot] Saved $filename"
    }

    $testPages = @(
        @{ name = "en_home"; url = "http://localhost:$HttpPort/"; lang = "en" },
        @{ name = "ar_home"; url = "http://localhost:$HttpPort/ar/"; lang = "ar" },
        @{ name = "en_salary"; url = "http://localhost:$HttpPort/saudi-salary-calculator/"; lang = "en" },
        @{ name = "ar_salary"; url = "http://localhost:$HttpPort/ar/saudi-salary-calculator/"; lang = "ar" },
        @{ name = "en_about"; url = "http://localhost:$HttpPort/about/"; lang = "en" },
        @{ name = "ar_about"; url = "http://localhost:$HttpPort/ar/about/"; lang = "ar" }
    )

    $allResults = @()

    foreach ($p in $testPages) {
        Write-Host "`n========================================================"
        Write-Host " TESTING PAGE: $($p.name) ($($p.url))"
        Write-Host "========================================================"

        foreach ($theme in @("dark", "light")) {
            Write-Host "`n--- Theme: $theme ---"
            Send-PageCmd "Page.navigate" @{ url = $p.url } | Out-Null
            Start-Sleep -Seconds 2

            # Set theme
            Send-PageCmd "Runtime.evaluate" @{ expression = "document.documentElement.setAttribute('data-theme', '$theme'); localStorage.setItem('dch_theme', '$theme');" } | Out-Null
            Start-Sleep -Milliseconds 400

            # 1. Test Explore Tools Dropdown
            $expTestExpr = @"
            (function() {
                var btn = document.getElementById('exploreToolsBtn');
                var drop = document.getElementById('exploreToolsDropdown');
                if (!btn) return { error: 'no explore btn' };

                // Step A: Focus
                btn.focus();
                var csFocus = window.getComputedStyle(btn);
                var focusBg = csFocus.backgroundColor;
                var focusColor = csFocus.color;
                var focusOutline = csFocus.outline;

                // Step B: Click to open
                btn.click();
                var csOpen = window.getComputedStyle(btn);
                var openBg = csOpen.backgroundColor;
                var openClasses = drop.className;

                // Step C: Click to close
                btn.click();
                var csClosed = window.getComputedStyle(btn);
                var closedBg = csClosed.backgroundColor;
                var closedClasses = drop.className;
                var closedFocused = (document.activeElement === btn);

                // Step D: Blur
                btn.blur();
                var csBlur = window.getComputedStyle(btn);
                var blurBg = csBlur.backgroundColor;

                return {
                    trigger: 'exploreToolsBtn',
                    focusBg: focusBg,
                    focusColor: focusColor,
                    focusOutline: focusOutline,
                    openBg: openBg,
                    openClasses: openClasses,
                    closedBg: closedBg,
                    closedClasses: closedClasses,
                    closedFocused: closedFocused,
                    blurBg: blurBg
                };
            })()
"@
            $expRes = Send-PageCmd "Runtime.evaluate" @{ expression = $expTestExpr; returnByValue = $true }
            $expData = $expRes.result.result.value
            Write-Host "  ExploreToolsBtn:" ($expData | ConvertTo-Json -Compress)

            # 2. Test About Us Disclosure Arrow
            $aboutArrowExpr = @"
            (function() {
                var arrowBtn = document.querySelector('#aboutUsDropdown .about-arrow-btn') || document.querySelector('#aboutUsDropdown .nav-dropdown-btn');
                var drop = document.getElementById('aboutUsDropdown');
                if (!arrowBtn) return { error: 'no about arrow btn' };

                // Step A: Focus
                arrowBtn.focus();
                var csFocus = window.getComputedStyle(arrowBtn);
                var focusBg = csFocus.backgroundColor;
                var focusColor = csFocus.color;
                var focusOutline = csFocus.outline;

                // Step B: Click to open
                arrowBtn.click();
                var csOpen = window.getComputedStyle(arrowBtn);
                var openBg = csOpen.backgroundColor;
                var openClasses = drop.className;

                // Step C: Click to close
                arrowBtn.click();
                var csClosed = window.getComputedStyle(arrowBtn);
                var closedBg = csClosed.backgroundColor;
                var closedClasses = drop.className;
                var closedFocused = (document.activeElement === arrowBtn);

                // Step D: Blur
                arrowBtn.blur();
                var csBlur = window.getComputedStyle(arrowBtn);
                var blurBg = csBlur.backgroundColor;

                return {
                    trigger: 'aboutArrowBtn',
                    focusBg: focusBg,
                    focusColor: focusColor,
                    focusOutline: focusOutline,
                    openBg: openBg,
                    openClasses: openClasses,
                    closedBg: closedBg,
                    closedClasses: closedClasses,
                    closedFocused: closedFocused,
                    blurBg: blurBg
                };
            })()
"@
            $arrowRes = Send-PageCmd "Runtime.evaluate" @{ expression = $aboutArrowExpr; returnByValue = $true }
            $arrowData = $arrowRes.result.result.value
            Write-Host "  AboutArrowBtn:" ($arrowData | ConvertTo-Json -Compress)

            # 3. Test Current Category Btn if present
            $catBtnExpr = @"
            (function() {
                var catBtn = document.getElementById('currentCategoryBtn');
                var drop = document.getElementById('currentCategoryDropdown');
                if (!catBtn) return null;

                catBtn.focus();
                var csFocus = window.getComputedStyle(catBtn);
                var focusBg = csFocus.backgroundColor;
                var focusColor = csFocus.color;

                catBtn.click();
                var csOpen = window.getComputedStyle(catBtn);
                var openBg = csOpen.backgroundColor;
                var openClasses = drop ? drop.className : '';

                catBtn.click();
                var csClosed = window.getComputedStyle(catBtn);
                var closedBg = csClosed.backgroundColor;
                var closedClasses = drop ? drop.className : '';
                var closedFocused = (document.activeElement === catBtn);

                catBtn.blur();

                return {
                    trigger: 'currentCategoryBtn',
                    focusBg: focusBg,
                    focusColor: focusColor,
                    openBg: openBg,
                    openClasses: openClasses,
                    closedBg: closedBg,
                    closedClasses: closedClasses,
                    closedFocused: closedFocused
                };
            })()
"@
            $catRes = Send-PageCmd "Runtime.evaluate" @{ expression = $catBtnExpr; returnByValue = $true }
            $catData = $catRes.result.result.value
            if ($catData) {
                Write-Host "  CurrentCategoryBtn:" ($catData | ConvertTo-Json -Compress)
            }

            # Capture visual screenshot
            Capture-HeaderShot "qa_header_$($p.name)_$($theme).png"

            $allResults += [PSCustomObject]@{
                Page = $p.name
                Theme = $theme
                ExploreTools = $expData
                AboutArrow = $arrowData
                CurrentCat = $catData
            }
        }
    }

    # Summary analysis
    Write-Host "`n========================================================"
    Write-Host " QA VALIDATION SUMMARY & WHITE FLASH VERIFICATION"
    Write-Host "========================================================"
    $hasWhiteFlashInDark = $false

    foreach ($r in $allResults) {
        if ($r.Theme -eq "dark") {
            # Check if any dark focusBg or closedBg contains rgb(241, 245, 249)
            if ($r.ExploreTools.focusBg -match "241,\s*245,\s*249" -or $r.ExploreTools.closedBg -match "241,\s*245,\s*249") {
                Write-Host "  [FAIL] White flash detected in dark theme ExploreTools on $($r.Page)" -ForegroundColor Red
                $hasWhiteFlashInDark = $true
            }
            if ($r.AboutArrow.focusBg -match "241,\s*245,\s*249" -or $r.AboutArrow.closedBg -match "241,\s*245,\s*249") {
                Write-Host "  [FAIL] White flash detected in dark theme AboutArrow on $($r.Page)" -ForegroundColor Red
                $hasWhiteFlashInDark = $true
            }
            if ($r.CurrentCat -and ($r.CurrentCat.focusBg -match "241,\s*245,\s*249" -or $r.CurrentCat.closedBg -match "241,\s*245,\s*249")) {
                Write-Host "  [FAIL] White flash detected in dark theme CurrentCategoryBtn on $($r.Page)" -ForegroundColor Red
                $hasWhiteFlashInDark = $true
            }
        }
    }

    if (-not $hasWhiteFlashInDark) {
        Write-Host "  [PASS] ZERO WHITE FLASHES DETECTED IN DARK THEME! ALL DROPDOWN TRIGGERS PASS 100%!" -ForegroundColor Green
    }

    $summaryPath = Join-Path $ArtifactsDir "qa_header_white_flash_summary.json"
    $allResults | ConvertTo-Json -Depth 6 | Set-Content $summaryPath -Encoding UTF8
    Write-Host "Saved summary JSON to $summaryPath"

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    try { Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue } catch {}
    try { Stop-Process -Id $serverProcess.Id -Force -ErrorAction SilentlyContinue } catch {}
}
