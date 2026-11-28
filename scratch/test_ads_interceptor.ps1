param([int]$port = 16555, [int]$cdpPort = 19555)

$serverProc = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File scratch/test_server_instance.ps1" -PassThru
Start-Sleep -Seconds 2

$tempProfile = Join-Path $env:TEMP ("chrome_cdp_debug4_" + [System.Guid]::NewGuid().ToString("N"))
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

    # Inject setter interceptor BEFORE page loads
    Send-CDP "Page.addScriptToEvaluateOnNewDocument" @{
        source = @"
        (function() {
            var _ads = window.adsbygoogle || [];
            _ads.pauseAdRequests = 1;
            Object.defineProperty(window, 'adsbygoogle', {
                configurable: true,
                get: function() { return _ads; },
                set: function(v) {
                    if (v && typeof v === 'object') { v.pauseAdRequests = 1; }
                    _ads = v;
                }
            });
        })();
"@
    } | Out-Null

    Send-CDP "Page.navigate" @{ url = "http://localhost:$port/?owner=waqar_lock" } | Out-Null
    Start-Sleep -Milliseconds 1500

    $r = Send-CDP "Runtime.evaluate" @{ expression = "window.adsbygoogle.pauseAdRequests"; returnByValue = $true }
    Write-Output "Result of pauseAdRequests with interceptor: $($r.result.result.value)"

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
