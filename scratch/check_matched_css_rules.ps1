param(
    [string]$TargetUrl = "https://dailycalchubs.com/",
    [string]$Theme = "dark",
    [string]$Selector = "#exploreToolsBtn",
    [int]$CdpPort = 9891
)

$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_rules_" + [System.Guid]::NewGuid().ToString("N"))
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

    # Get root node
    $doc = Send-PageCmd "DOM.getDocument" @{}
    $rootNodeId = $doc.result.root.nodeId

    # Query selector
    $nodeRes = Send-PageCmd "DOM.querySelector" @{ nodeId = $rootNodeId; selector = $Selector }
    $targetNodeId = $nodeRes.result.nodeId
    Write-Host "Found nodeId: $targetNodeId for selector: $Selector"

    # Get matched styles in default state
    $matched = Send-PageCmd "CSS.getMatchedStylesForNode" @{ nodeId = $targetNodeId }

    Write-Host "`n=== MATCHED RULES AFFECTING BACKGROUND FOR $Selector (Theme: $Theme) ==="
    foreach ($mr in $matched.result.matchedCSSRules) {
        $rule = $mr.rule
        $sel = $rule.selectorList.text
        $bgProp = $rule.style.cssProperties | Where-Object { $_.name -in @('background', 'background-color', 'outline', 'outline-color', 'outline-style') }
        if ($bgProp) {
            Write-Host "Selector: $sel"
            Write-Host "  Source: $($rule.styleSheetId)"
            foreach ($p in $bgProp) {
                Write-Host "    $($p.name): $($p.value) $(if ($p.important) {'!important'})"
            }
        }
    }

    # Now simulate focus on button
    Write-Host "`n--- Simulating focus and re-checking styles ---"
    Send-PageCmd "Runtime.evaluate" @{ expression = "document.querySelector('$Selector').focus();" } | Out-Null
    Start-Sleep -Milliseconds 200

    $matchedFocused = Send-PageCmd "CSS.getMatchedStylesForNode" @{ nodeId = $targetNodeId }
    Write-Host "`n=== MATCHED RULES WHEN FOCUSED ==="
    foreach ($mr in $matchedFocused.result.matchedCSSRules) {
        $rule = $mr.rule
        $sel = $rule.selectorList.text
        $bgProp = $rule.style.cssProperties | Where-Object { $_.name -in @('background', 'background-color', 'outline', 'outline-color', 'outline-style') }
        if ($bgProp) {
            Write-Host "Selector: $sel"
            foreach ($p in $bgProp) {
                Write-Host "    $($p.name): $($p.value) $(if ($p.important) {'!important'})"
            }
        }
    }

    # Re-evaluate computed style after transition finishes
    $finalCs = Send-PageCmd "Runtime.evaluate" @{
        expression = "var cs = window.getComputedStyle(document.querySelector('$Selector')); ({ bg: cs.backgroundColor, color: cs.color, outline: cs.outline });"
        returnByValue = $true
    }
    Write-Host "`nFinal computed style after focus:"
    $finalCs.result.result.value | ConvertTo-Json | Write-Host

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    try { Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue } catch {}
}
