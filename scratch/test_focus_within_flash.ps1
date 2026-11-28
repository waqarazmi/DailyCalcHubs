param(
    [string]$TargetUrl = "https://dailycalchubs.com/",
    [int]$CdpPort = 9890
)

$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_test_flash_" + [System.Guid]::NewGuid().ToString("N"))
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

    Send-PageCmd "Page.navigate" @{ url = $TargetUrl } | Out-Null
    Start-Sleep -Seconds 3

    # Switch to dark theme
    Send-PageCmd "Runtime.evaluate" @{ expression = "document.documentElement.setAttribute('data-theme', 'dark'); localStorage.setItem('dch_theme', 'dark');" } | Out-Null
    Start-Sleep -Milliseconds 500

    # Test what happens when exploreToolsBtn has focus but parent does not have .active
    $testExpr = @"
    (function() {
        var btn = document.getElementById('exploreToolsBtn');
        var drop = document.getElementById('exploreToolsDropdown');
        drop.classList.remove('active'); // Not active
        btn.focus(); // But button is focused, so drop has :focus-within!
        var cs = window.getComputedStyle(btn);
        return {
            target: 'exploreToolsBtn focused while drop is not .active',
            btnBg: cs.backgroundColor,
            btnColor: cs.color,
            parentHasActive: drop.classList.contains('active'),
            isBtnFocused: document.activeElement === btn
        };
    })()
"@
    $res = Send-PageCmd "Runtime.evaluate" @{ expression = $testExpr; returnByValue = $true }
    Write-Host "Result 1:"
    $res.result.result.value | ConvertTo-Json | Write-Host

    # Also test what happens during mousedown if mouse moves slightly or on click toggle
    $toggleExpr = @"
    (function() {
        var btn = document.getElementById('exploreToolsBtn');
        var drop = document.getElementById('exploreToolsDropdown');
        // Click once to open
        btn.click();
        var state1 = {
            step: 'after first click (opened)',
            btnBg: window.getComputedStyle(btn).backgroundColor,
            dropClasses: drop.className
        };
        // Click again to close
        btn.click();
        var state2 = {
            step: 'after second click (closed, but button still focused)',
            btnBg: window.getComputedStyle(btn).backgroundColor,
            dropClasses: drop.className,
            isFocused: document.activeElement === btn
        };
        return { state1: state1, state2: state2 };
    })()
"@
    $res2 = Send-PageCmd "Runtime.evaluate" @{ expression = $toggleExpr; returnByValue = $true }
    Write-Host "Result 2 (Toggle):"
    $res2.result.result.value | ConvertTo-Json -Depth 4 | Write-Host

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    try { Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue } catch {}
}
