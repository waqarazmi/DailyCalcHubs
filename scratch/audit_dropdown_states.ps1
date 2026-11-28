param(
    [string]$TargetUrl = "https://dailycalchubs.com/",
    [string]$Theme = "dark", # "light" or "dark"
    [int]$CdpPort = 9888
)

$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_audit_" + [System.Guid]::NewGuid().ToString("N"))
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

    Write-Host "Navigating to $TargetUrl..."
    Send-PageCmd "Page.navigate" @{ url = $TargetUrl } | Out-Null
    Start-Sleep -Seconds 3

    # Set theme
    if ($Theme -eq "dark") {
        Send-PageCmd "Runtime.evaluate" @{ expression = "document.documentElement.setAttribute('data-theme', 'dark'); localStorage.setItem('dch_theme', 'dark');" } | Out-Null
    } else {
        Send-PageCmd "Runtime.evaluate" @{ expression = "document.documentElement.setAttribute('data-theme', 'light'); localStorage.setItem('dch_theme', 'light');" } | Out-Null
    }
    Start-Sleep -Milliseconds 500

    $getStylesExpr = @"
    (function() {
        function getInfo(el) {
            if (!el) return null;
            var cs = window.getComputedStyle(el);
            var rect = el.getBoundingClientRect();
            return {
                tag: el.tagName,
                id: el.id,
                className: el.className,
                bg: cs.backgroundColor,
                color: cs.color,
                outline: cs.outline,
                boxShadow: cs.boxShadow,
                border: cs.border,
                rect: { x: Math.round(rect.x), y: Math.round(rect.y), width: Math.round(rect.width), height: Math.round(rect.height) }
            };
        }
        
        var exploreBtn = document.getElementById('exploreToolsBtn');
        var aboutDropdown = document.getElementById('aboutUsDropdown');
        var aboutHubLink = aboutDropdown ? aboutDropdown.querySelector('.about-hub-link') : null;
        var aboutArrowBtn = aboutDropdown ? aboutDropdown.querySelector('.about-arrow-btn') : null;
        var currentCatBtn = document.getElementById('currentCategoryBtn');
        
        return {
            exploreBtn: getInfo(exploreBtn),
            aboutDropdown: getInfo(aboutDropdown),
            aboutHubLink: getInfo(aboutHubLink),
            aboutArrowBtn: getInfo(aboutArrowBtn),
            currentCatBtn: getInfo(currentCatBtn)
        };
    })()
"@

    Write-Host "`n================ DEFAULT STATE ($Theme theme) ================"
    $defaultRes = Send-PageCmd "Runtime.evaluate" @{ expression = $getStylesExpr; returnByValue = $true }
    $defaultRes.result.result.value | ConvertTo-Json -Depth 5 | Write-Host

    # 1. Hover on ExploreToolsBtn
    Write-Host "`n================ HOVER ON EXPLORE TOOLS BTN ================"
    $hoverExploreExpr = @"
    (function() {
        var btn = document.getElementById('exploreToolsBtn');
        if (!btn) return null;
        // Dispatch mouseenter
        btn.dispatchEvent(new MouseEvent('mouseenter', { bubbles: true }));
        var cs = window.getComputedStyle(btn);
        return {
            bg: cs.backgroundColor,
            color: cs.color,
            outline: cs.outline
        };
    })()
"@
    $hoverExpRes = Send-PageCmd "Runtime.evaluate" @{ expression = $hoverExploreExpr; returnByValue = $true }
    $hoverExpRes.result.result.value | ConvertTo-Json -Depth 5 | Write-Host

    # 2. Simulate Mouse Click on ExploreToolsBtn
    # In browser, mouse click causes: mousedown (:active), then mouseup, then click, and the element receives focus (:focus, :focus-within)
    Write-Host "`n================ CLICK ON EXPLORE TOOLS BTN ================"
    $clickExploreExpr = @"
    (function() {
        var btn = document.getElementById('exploreToolsBtn');
        var dropdown = document.getElementById('exploreToolsDropdown');
        if (!btn) return null;
        
        btn.click(); // Fires click event
        btn.focus(); // Browser focuses button
        
        var csBtn = window.getComputedStyle(btn);
        var csDrop = window.getComputedStyle(dropdown);
        return {
            btnClasses: btn.className,
            btnBg: csBtn.backgroundColor,
            btnColor: csBtn.color,
            btnOutline: csBtn.outline,
            dropClasses: dropdown.className,
            dropBg: csDrop.backgroundColor,
            hasActiveParent: dropdown.classList.contains('active'),
            isBtnFocused: document.activeElement === btn
        };
    })()
"@
    $clickExpRes = Send-PageCmd "Runtime.evaluate" @{ expression = $clickExploreExpr; returnByValue = $true }
    $clickExpRes.result.result.value | ConvertTo-Json -Depth 5 | Write-Host

    # 3. Simulate Mouse Click on About Arrow Btn
    Write-Host "`n================ CLICK ON ABOUT ARROW BTN ================"
    $clickAboutArrowExpr = @"
    (function() {
        var arrowBtn = document.querySelector('#aboutUsDropdown .about-arrow-btn');
        var hubLink = document.querySelector('#aboutUsDropdown .about-hub-link');
        var dropdown = document.getElementById('aboutUsDropdown');
        if (!arrowBtn) return null;
        
        arrowBtn.click();
        arrowBtn.focus();
        
        var csArrow = window.getComputedStyle(arrowBtn);
        var csHub = hubLink ? window.getComputedStyle(hubLink) : null;
        var csDrop = window.getComputedStyle(dropdown);
        return {
            arrowClasses: arrowBtn.className,
            arrowBg: csArrow.backgroundColor,
            arrowColor: csArrow.color,
            arrowOutline: csArrow.outline,
            hubBg: csHub ? csHub.backgroundColor : null,
            hubColor: csHub ? csHub.color : null,
            dropClasses: dropdown.className,
            dropBg: csDrop.backgroundColor,
            hasActiveParent: dropdown.classList.contains('active'),
            isArrowFocused: document.activeElement === arrowBtn
        };
    })()
"@
    $clickAboutArrowRes = Send-PageCmd "Runtime.evaluate" @{ expression = $clickAboutArrowExpr; returnByValue = $true }
    $clickAboutArrowRes.result.result.value | ConvertTo-Json -Depth 5 | Write-Host

    # 4. Simulate Mouse Click on About Hub Link
    Write-Host "`n================ CLICK / FOCUS ON ABOUT HUB LINK ================"
    $clickAboutHubExpr = @"
    (function() {
        var hubLink = document.querySelector('#aboutUsDropdown .about-hub-link');
        var dropdown = document.getElementById('aboutUsDropdown');
        if (!hubLink) return null;
        
        hubLink.focus();
        
        var csHub = window.getComputedStyle(hubLink);
        var csDrop = window.getComputedStyle(dropdown);
        return {
            hubClasses: hubLink.className,
            hubBg: csHub.backgroundColor,
            hubColor: csHub.color,
            hubOutline: csHub.outline,
            dropClasses: dropdown.className,
            dropBg: csDrop.backgroundColor,
            isHubFocused: document.activeElement === hubLink
        };
    })()
"@
    $clickAboutHubRes = Send-PageCmd "Runtime.evaluate" @{ expression = $clickAboutHubExpr; returnByValue = $true }
    $clickAboutHubRes.result.result.value | ConvertTo-Json -Depth 5 | Write-Host

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    try { Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue } catch {}
}
