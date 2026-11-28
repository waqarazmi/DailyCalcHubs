param(
    [string]$TargetUrl = "https://dailycalchubs.com/",
    [string]$Theme = "light",
    [string]$Selector = "#exploreToolsBtn",
    [string]$OutputPrefix = "explore_tools_light",
    [int]$CdpPort = 9889
)

$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_click_" + [System.Guid]::NewGuid().ToString("N"))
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

    if ($Theme -eq "dark") {
        Send-PageCmd "Runtime.evaluate" @{ expression = "document.documentElement.setAttribute('data-theme', 'dark'); localStorage.setItem('dch_theme', 'dark');" } | Out-Null
    } else {
        Send-PageCmd "Runtime.evaluate" @{ expression = "document.documentElement.setAttribute('data-theme', 'light'); localStorage.setItem('dch_theme', 'light');" } | Out-Null
    }
    Start-Sleep -Milliseconds 500

    # Get target coordinates
    $coordExpr = @"
    (function() {
        var el = document.querySelector('$Selector');
        if (!el) return null;
        var r = el.getBoundingClientRect();
        return {
            x: Math.round(r.left + r.width / 2),
            y: Math.round(r.top + r.height / 2),
            rect: { x: r.left, y: r.top, w: r.width, h: r.height }
        };
    })()
"@
    $coordRes = Send-PageCmd "Runtime.evaluate" @{ expression = $coordExpr; returnByValue = $true }
    $coords = $coordRes.result.result.value
    if (-not $coords) {
        Write-Host "Element $Selector NOT FOUND!"
        return
    }

    $cx = [int]$coords.x
    $cy = [int]$coords.y
    Write-Host "Target coordinates for $Selector : ($cx, $cy)"

    $artDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"

    function Capture-HeaderClip($filename) {
        $clip = @{ x = 0; y = 0; width = 1280; height = 180; scale = 1 }
        $shot = Send-PageCmd "Page.captureScreenshot" @{ format = "png"; clip = $clip }
        $bytes = [System.Convert]::FromBase64String($shot.result.data)
        $path = Join-Path $artDir $filename
        [System.IO.File]::WriteAllBytes($path, $bytes)
        Write-Host "Saved clip: $filename"
    }

    function Get-Computed($stateName) {
        $expr = @"
        (function() {
            var el = document.querySelector('$Selector');
            var cs = window.getComputedStyle(el);
            var parent = el.parentElement;
            var pcs = parent ? window.getComputedStyle(parent) : null;
            return {
                state: '$stateName',
                tag: el.tagName,
                id: el.id,
                classes: el.className,
                bg: cs.backgroundColor,
                color: cs.color,
                outline: cs.outline,
                outlineColor: cs.outlineColor,
                outlineStyle: cs.outlineStyle,
                outlineWidth: cs.outlineWidth,
                boxShadow: cs.boxShadow,
                border: cs.border,
                parentClasses: parent ? parent.className : '',
                parentBg: pcs ? pcs.backgroundColor : '',
                isFocused: document.activeElement === el
            };
        })()
"@
        $res = Send-PageCmd "Runtime.evaluate" @{ expression = $expr; returnByValue = $true }
        return $res.result.result.value
    }

    # 1. DEFAULT
    $resDefault = Get-Computed "default"
    Capture-HeaderClip ("${OutputPrefix}_1_default.png")

    # 2. HOVER (move mouse over)
    Send-PageCmd "Input.dispatchMouseEvent" @{ type = "mouseMoved"; x = $cx; y = $cy } | Out-Null
    Start-Sleep -Milliseconds 200
    $resHover = Get-Computed "hover"
    Capture-HeaderClip ("${OutputPrefix}_2_hover.png")

    # 3. MOUSEDOWN / ACTIVE (press mouse button down)
    Send-PageCmd "Input.dispatchMouseEvent" @{ type = "mousePressed"; x = $cx; y = $cy; button = "left"; clickCount = 1 } | Out-Null
    Start-Sleep -Milliseconds 150
    $resActive = Get-Computed "mousedown_active"
    Capture-HeaderClip ("${OutputPrefix}_3_mousedown_active.png")

    # 4. MOUSEUP / FOCUSED (release mouse button)
    Send-PageCmd "Input.dispatchMouseEvent" @{ type = "mouseReleased"; x = $cx; y = $cy; button = "left"; clickCount = 1 } | Out-Null
    Start-Sleep -Milliseconds 300
    $resFocused = Get-Computed "mouseup_focused_open"
    Capture-HeaderClip ("${OutputPrefix}_4_mouseup_focused_open.png")

    # 5. BLUR / CLICK AWAY (click outside on header area)
    Send-PageCmd "Input.dispatchMouseEvent" @{ type = "mousePressed"; x = 200; y = 20; button = "left"; clickCount = 1 } | Out-Null
    Send-PageCmd "Input.dispatchMouseEvent" @{ type = "mouseReleased"; x = 200; y = 20; button = "left"; clickCount = 1 } | Out-Null
    Start-Sleep -Milliseconds 300
    $resClosed = Get-Computed "closed_blur"
    Capture-HeaderClip ("${OutputPrefix}_5_closed_blur.png")

    Write-Host "`n=== RESULTS FOR $Selector ($Theme theme) ==="
    @($resDefault, $resHover, $resActive, $resFocused, $resClosed) | ConvertTo-Json -Depth 4 | Write-Host

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    try { Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue } catch {}
}
