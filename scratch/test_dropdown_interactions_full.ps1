param(
    [int]$HttpPort = 8089,
    [int]$CdpPort = 9898
)

$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}
try { Get-Process -Name "powershell" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*http_server.ps1*" } | Stop-Process -Force } catch {}

$serverProcess = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_int_qa_" + [System.Guid]::NewGuid().ToString("N"))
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

    Send-PageCmd "Page.navigate" @{ url = "http://localhost:$HttpPort/saudi-salary-calculator/" } | Out-Null
    Start-Sleep -Seconds 2

    # Test in both themes
    foreach ($theme in @("dark", "light")) {
        Write-Host "`n=== TESTING INTERACTIONS IN $theme THEME ==="
        Send-PageCmd "Runtime.evaluate" @{ expression = "document.documentElement.setAttribute('data-theme', '$theme'); localStorage.setItem('dch_theme', '$theme');" } | Out-Null
        Start-Sleep -Milliseconds 300

        $testExpr = @"
        (function() {
            var results = {};
            
            // 1. Explore Tools
            var expBtn = document.getElementById('exploreToolsBtn');
            var expDrop = document.getElementById('exploreToolsDropdown');
            var expArrow = expBtn ? expBtn.querySelector('.nav-dropdown-arrow') : null;
            if (expBtn && expDrop) {
                expBtn.click();
                var openState = {
                    hasActive: expDrop.classList.contains('active'),
                    ariaExpanded: expBtn.getAttribute('aria-expanded'),
                    arrowTransform: expArrow ? window.getComputedStyle(expArrow).transform : '',
                    bg: window.getComputedStyle(expBtn).backgroundColor,
                    color: window.getComputedStyle(expBtn).color
                };
                expBtn.click();
                var closedState = {
                    hasActive: expDrop.classList.contains('active'),
                    ariaExpanded: expBtn.getAttribute('aria-expanded'),
                    bg: window.getComputedStyle(expBtn).backgroundColor,
                    color: window.getComputedStyle(expBtn).color
                };
                results.exploreTools = { open: openState, closed: closedState };
            }

            // 2. About Us Arrow
            var aboutArrow = document.querySelector('#aboutUsDropdown .about-arrow-btn');
            var aboutDrop = document.getElementById('aboutUsDropdown');
            var arrowIcon = aboutArrow ? aboutArrow.querySelector('.nav-dropdown-arrow') : null;
            if (aboutArrow && aboutDrop) {
                aboutArrow.click();
                var openState2 = {
                    hasActive: aboutDrop.classList.contains('active'),
                    ariaExpanded: aboutArrow.getAttribute('aria-expanded'),
                    arrowTransform: arrowIcon ? window.getComputedStyle(arrowIcon).transform : '',
                    btnBg: window.getComputedStyle(aboutArrow).backgroundColor,
                    dropBg: window.getComputedStyle(aboutDrop).backgroundColor
                };
                aboutArrow.click();
                var closedState2 = {
                    hasActive: aboutDrop.classList.contains('active'),
                    ariaExpanded: aboutArrow.getAttribute('aria-expanded'),
                    btnBg: window.getComputedStyle(aboutArrow).backgroundColor,
                    dropBg: window.getComputedStyle(aboutDrop).backgroundColor
                };
                results.aboutUs = { open: openState2, closed: closedState2 };
            }

            // 3. Current Category
            var catBtn = document.getElementById('currentCategoryBtn');
            var catDrop = document.getElementById('currentCategoryDropdown');
            if (catBtn && catDrop) {
                catBtn.click();
                var openState3 = {
                    hasActive: catDrop.classList.contains('active'),
                    ariaExpanded: catBtn.getAttribute('aria-expanded'),
                    bg: window.getComputedStyle(catBtn).backgroundColor,
                    color: window.getComputedStyle(catBtn).color
                };
                catBtn.click();
                var closedState3 = {
                    hasActive: catDrop.classList.contains('active'),
                    ariaExpanded: catBtn.getAttribute('aria-expanded'),
                    bg: window.getComputedStyle(catBtn).backgroundColor,
                    color: window.getComputedStyle(catBtn).color
                };
                results.currentCat = { open: openState3, closed: closedState3 };
            }

            return results;
        })()
"@
        $res = Send-PageCmd "Runtime.evaluate" @{ expression = $testExpr; returnByValue = $true }
        $res.result.result.value | ConvertTo-Json -Depth 5 | Write-Host
    }

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    try { Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue } catch {}
    try { Stop-Process -Id $serverProcess.Id -Force -ErrorAction SilentlyContinue } catch {}
}
