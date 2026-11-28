param(
    [string]$TargetUrl = "https://dailycalchubs.com/",
    [int]$CdpPort = 9892
)

$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_pseudo_" + [System.Guid]::NewGuid().ToString("N"))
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

    $doc = Send-PageCmd "DOM.getDocument" @{}
    $rootNodeId = $doc.result.root.nodeId

    $nodeRes = Send-PageCmd "DOM.querySelector" @{ nodeId = $rootNodeId; selector = "#exploreToolsBtn" }
    $exploreNodeId = $nodeRes.result.nodeId

    $nodeRes2 = Send-PageCmd "DOM.querySelector" @{ nodeId = $rootNodeId; selector = ".about-arrow-btn" }
    $arrowNodeId = $nodeRes2.result.nodeId

    $nodeRes3 = Send-PageCmd "DOM.querySelector" @{ nodeId = $rootNodeId; selector = ".about-hub-link" }
    $hubNodeId = $nodeRes3.result.nodeId

    # Force pseudo-classes
    foreach ($theme in @("light", "dark")) {
        Write-Host "`n========================================================"
        Write-Host "                TESTING THEME: $theme"
        Write-Host "========================================================"
        Send-PageCmd "Runtime.evaluate" @{ expression = "document.documentElement.setAttribute('data-theme', '$theme');" } | Out-Null
        Start-Sleep -Milliseconds 200

        foreach ($target in @(@{ name = "exploreToolsBtn"; id = $exploreNodeId }, @{ name = "aboutArrowBtn"; id = $arrowNodeId }, @{ name = "aboutHubLink"; id = $hubNodeId })) {
            if (-not $target.id) { continue }
            Write-Host "`n--- Target: $($target.name) ---"
            
            # Default
            $cs0 = Send-PageCmd "CSS.getComputedStyleForNode" @{ nodeId = $target.id }
            $bg0 = ($cs0.result.computedStyle | Where-Object { $_.name -eq 'background-color' }).value
            $c0 = ($cs0.result.computedStyle | Where-Object { $_.name -eq 'color' }).value
            Write-Host "  DEFAULT: bg = $bg0, color = $c0"

            # Hover
            Send-PageCmd "CSS.forcePseudoState" @{ nodeId = $target.id; forcedPseudoClasses = @("hover") } | Out-Null
            $csH = Send-PageCmd "CSS.getComputedStyleForNode" @{ nodeId = $target.id }
            $bgH = ($csH.result.computedStyle | Where-Object { $_.name -eq 'background-color' }).value
            $cH = ($csH.result.computedStyle | Where-Object { $_.name -eq 'color' }).value
            Write-Host "  HOVER: bg = $bgH, color = $cH"

            # Active (mouse down)
            Send-PageCmd "CSS.forcePseudoState" @{ nodeId = $target.id; forcedPseudoClasses = @("active", "hover") } | Out-Null
            $csA = Send-PageCmd "CSS.getComputedStyleForNode" @{ nodeId = $target.id }
            $bgA = ($csA.result.computedStyle | Where-Object { $_.name -eq 'background-color' }).value
            $cA = ($csA.result.computedStyle | Where-Object { $_.name -eq 'color' }).value
            Write-Host "  ACTIVE (:active + :hover): bg = $bgA, color = $cA"

            # Focus
            Send-PageCmd "CSS.forcePseudoState" @{ nodeId = $target.id; forcedPseudoClasses = @("focus") } | Out-Null
            $csF = Send-PageCmd "CSS.getComputedStyleForNode" @{ nodeId = $target.id }
            $bgF = ($csF.result.computedStyle | Where-Object { $_.name -eq 'background-color' }).value
            $cF = ($csF.result.computedStyle | Where-Object { $_.name -eq 'color' }).value
            Write-Host "  FOCUS (:focus): bg = $bgF, color = $cF"

            # Focus-visible
            Send-PageCmd "CSS.forcePseudoState" @{ nodeId = $target.id; forcedPseudoClasses = @("focus-visible") } | Out-Null
            $csFv = Send-PageCmd "CSS.getComputedStyleForNode" @{ nodeId = $target.id }
            $bgFv = ($csFv.result.computedStyle | Where-Object { $_.name -eq 'background-color' }).value
            $cFv = ($csFv.result.computedStyle | Where-Object { $_.name -eq 'color' }).value
            $outFv = ($csFv.result.computedStyle | Where-Object { $_.name -eq 'outline-color' }).value
            Write-Host "  FOCUS-VISIBLE (:focus-visible): bg = $bgFv, color = $cFv, outline = $outFv"

            # Clear pseudo
            Send-PageCmd "CSS.forcePseudoState" @{ nodeId = $target.id; forcedPseudoClasses = @() } | Out-Null
        }
    }

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    try { Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue } catch {}
}
