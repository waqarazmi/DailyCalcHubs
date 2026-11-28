param(
    [int]$HttpPort = 8089,
    [int]$CdpPort = 9896
)

$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}
try { Get-Process -Name "powershell" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*http_server.ps1*" } | Stop-Process -Force } catch {}

$serverProcess = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_kb_qa_" + [System.Guid]::NewGuid().ToString("N"))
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

    Send-PageCmd "Page.navigate" @{ url = "http://localhost:$HttpPort/" } | Out-Null
    Start-Sleep -Seconds 2

    $doc = Send-PageCmd "DOM.getDocument" @{}
    $rootNodeId = $doc.result.root.nodeId
    $nodeRes = Send-PageCmd "DOM.querySelector" @{ nodeId = $rootNodeId; selector = "#exploreToolsBtn" }
    $exploreNodeId = $nodeRes.result.nodeId

    $nodeRes2 = Send-PageCmd "DOM.querySelector" @{ nodeId = $rootNodeId; selector = ".about-arrow-btn" }
    $arrowNodeId = $nodeRes2.result.nodeId

    Write-Host "=== KEYBOARD FOCUS-VISIBLE AUDIT ==="
    foreach ($theme in @("light", "dark")) {
        Send-PageCmd "Runtime.evaluate" @{ expression = "document.documentElement.setAttribute('data-theme', '$theme');" } | Out-Null
        Start-Sleep -Milliseconds 200

        # Force focus-visible on exploreToolsBtn
        Send-PageCmd "CSS.forcePseudoState" @{ nodeId = $exploreNodeId; forcedPseudoClasses = @("focus-visible") } | Out-Null
        $csExp = Send-PageCmd "CSS.getComputedStyleForNode" @{ nodeId = $exploreNodeId }
        $expOutline = ($csExp.result.computedStyle | Where-Object { $_.name -eq 'outline-color' }).value
        $expStyle = ($csExp.result.computedStyle | Where-Object { $_.name -eq 'outline-style' }).value
        $expWidth = ($csExp.result.computedStyle | Where-Object { $_.name -eq 'outline-width' }).value
        Write-Host "  exploreToolsBtn ($theme): outline = $expWidth $expStyle $expOutline"

        # Force focus-visible on aboutArrowBtn
        Send-PageCmd "CSS.forcePseudoState" @{ nodeId = $arrowNodeId; forcedPseudoClasses = @("focus-visible") } | Out-Null
        $csArr = Send-PageCmd "CSS.getComputedStyleForNode" @{ nodeId = $arrowNodeId }
        $arrOutline = ($csArr.result.computedStyle | Where-Object { $_.name -eq 'outline-color' }).value
        $arrStyle = ($csArr.result.computedStyle | Where-Object { $_.name -eq 'outline-style' }).value
        $arrWidth = ($csArr.result.computedStyle | Where-Object { $_.name -eq 'outline-width' }).value
        Write-Host "  aboutArrowBtn ($theme): outline = $arrWidth $arrStyle $arrOutline"
    }

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    try { Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue } catch {}
    try { Stop-Process -Id $serverProcess.Id -Force -ErrorAction SilentlyContinue } catch {}
}
