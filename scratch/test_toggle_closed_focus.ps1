param(
    [string]$TargetUrl = "https://dailycalchubs.com/",
    [int]$CdpPort = 9894
)

$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_toggle_test_" + [System.Guid]::NewGuid().ToString("N"))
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

    $artDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"

    function Capture-HeaderClip($filename) {
        $clip = @{ x = 0; y = 0; width = 1280; height = 180; scale = 1 }
        $shot = Send-PageCmd "Page.captureScreenshot" @{ format = "png"; clip = $clip }
        $bytes = [System.Convert]::FromBase64String($shot.result.data)
        $path = Join-Path $artDir $filename
        [System.IO.File]::WriteAllBytes($path, $bytes)
        Write-Host "Saved clip: $filename"
    }

    # Step 1: Default
    Write-Host "--- Step 1: Default ---"
    Capture-HeaderClip "dark_toggle_1_default.png"

    # Step 2: Click to open
    Write-Host "--- Step 2: Click Explore Tools to Open ---"
    Send-PageCmd "Runtime.evaluate" @{ expression = "document.getElementById('exploreToolsBtn').click();" } | Out-Null
    Start-Sleep -Milliseconds 300
    $res1 = Send-PageCmd "Runtime.evaluate" @{
        expression = "var btn = document.getElementById('exploreToolsBtn'); ({ bg: window.getComputedStyle(btn).backgroundColor, color: window.getComputedStyle(btn).color });"
        returnByValue = $true
    }
    Write-Host "Opened state:" ($res1.result.result.value | ConvertTo-Json)
    Capture-HeaderClip "dark_toggle_2_opened.png"

    # Step 3: Click to close
    Write-Host "--- Step 3: Click Explore Tools to Close ---"
    Send-PageCmd "Runtime.evaluate" @{ expression = "document.getElementById('exploreToolsBtn').click();" } | Out-Null
    Start-Sleep -Milliseconds 300
    $res2 = Send-PageCmd "Runtime.evaluate" @{
        expression = "var btn = document.getElementById('exploreToolsBtn'); ({ bg: window.getComputedStyle(btn).backgroundColor, color: window.getComputedStyle(btn).color, isFocused: document.activeElement === btn });"
        returnByValue = $true
    }
    Write-Host "Closed state (focused):" ($res2.result.result.value | ConvertTo-Json)
    Capture-HeaderClip "dark_toggle_3_closed_focused.png"

    # Step 4: Now test About Us Arrow button toggle
    Write-Host "`n--- Step 4: Click About Arrow Button to Open ---"
    Send-PageCmd "Runtime.evaluate" @{ expression = "document.querySelector('#aboutUsDropdown .about-arrow-btn').click();" } | Out-Null
    Start-Sleep -Milliseconds 300
    $res3 = Send-PageCmd "Runtime.evaluate" @{
        expression = "var btn = document.querySelector('#aboutUsDropdown .about-arrow-btn'); ({ bg: window.getComputedStyle(btn).backgroundColor, color: window.getComputedStyle(btn).color });"
        returnByValue = $true
    }
    Write-Host "About arrow opened:" ($res3.result.result.value | ConvertTo-Json)
    Capture-HeaderClip "dark_toggle_4_about_opened.png"

    Write-Host "--- Step 5: Click About Arrow Button to Close ---"
    Send-PageCmd "Runtime.evaluate" @{ expression = "document.querySelector('#aboutUsDropdown .about-arrow-btn').click();" } | Out-Null
    Start-Sleep -Milliseconds 300
    $res4 = Send-PageCmd "Runtime.evaluate" @{
        expression = "var btn = document.querySelector('#aboutUsDropdown .about-arrow-btn'); ({ bg: window.getComputedStyle(btn).backgroundColor, color: window.getComputedStyle(btn).color, isFocused: document.activeElement === btn });"
        returnByValue = $true
    }
    Write-Host "About arrow closed (focused):" ($res4.result.result.value | ConvertTo-Json)
    Capture-HeaderClip "dark_toggle_5_about_closed_focused.png"

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    try { Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue } catch {}
}
