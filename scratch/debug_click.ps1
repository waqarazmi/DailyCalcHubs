param([int]$port = 16555, [int]$cdpPort = 19555)

$serverProc = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File scratch/test_server_instance.ps1" -PassThru
Start-Sleep -Seconds 2

$tempProfile = Join-Path $env:TEMP ("chrome_cdp_click_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$chromeProc = Start-Process "C:\Program Files\Google\Chrome\Application\chrome.exe" -ArgumentList @(
    "--remote-debugging-port=$cdpPort",
    "--user-data-dir=$tempProfile",
    "--headless=new",
    "--disable-gpu",
    "about:blank"
) -PassThru
Start-Sleep -Seconds 2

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

    # Set mock geo to SA
    Invoke-RestMethod "http://localhost:$port/set-geo?geo=SA" | Out-Null
    Send-CDP "Page.navigate" @{ url = "http://localhost:$port/?geo=SA" } | Out-Null
    Start-Sleep -Milliseconds 1200

    $initDisp = Eval-JS "document.getElementById('cookieConsentBanner') ? window.getComputedStyle(document.getElementById('cookieConsentBanner')).display : 'none'"
    Write-Output "Initial banner display (should be none): $initDisp"

    $clickResult = Eval-JS @"
    (function() {
        var link = document.querySelector('a[href=\"#cookie-settings\"], [data-cookie-settings]');
        if (!link) return 'no_link';
        link.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true }));
        var b = document.getElementById('cookieConsentBanner');
        return b ? window.getComputedStyle(b).display : 'no_banner';
    })()
"@
    Write-Output "After bubbling click dispatch: $clickResult"

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    if ($chromeProc -and -not $chromeProc.HasExited) {
        Stop-Process -Id $chromeProc.Id -Force -ErrorAction SilentlyContinue
    }
    try {
        Invoke-RestMethod "http://localhost:$port/quit" -ErrorAction SilentlyContinue | Out-Null
    } catch {}
    if ($serverProc -and -not $serverProc.HasExited) {
        Stop-Process -Id $serverProc.Id -Force -ErrorAction SilentlyContinue
    }
}
