$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) {
    $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"
}
$tempProfile = Join-Path $env:TEMP ("chrome_dbg_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null
$cdpPort = 9883

$chromeProc = Start-Process -FilePath $chromePath -ArgumentList @(
    "--remote-debugging-port=$cdpPort",
    "--user-data-dir=$tempProfile",
    "--headless=new",
    "https://dailycalchubs.com/saudi-iqama-calculator/"
) -PassThru

Start-Sleep -Seconds 3

try {
    $targetsJson = Invoke-RestMethod -Uri "http://localhost:$cdpPort/json"
    $pageTarget = $targetsJson | Where-Object { $_.type -eq "page" } | Select-Object -First 1

    $wsUri = [System.Uri]::new($pageTarget.webSocketDebuggerUrl)
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync($wsUri, [System.Threading.CancellationToken]::None).Wait()

    $cmdId = 100
    function Send-Cdp ($method, $params = @{}) {
        $cmdId++
        $msgObj = @{ id = $cmdId; method = $method; params = $params }
        $json = $msgObj | ConvertTo-Json -Compress -Depth 10
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
        $ws.SendAsync([System.ArraySegment[byte]]$bytes, [System.Net.WebSockets.WebSocketMessageType]::Text, $true, [System.Threading.CancellationToken]::None).Wait()

        $buffer = New-Object byte[] 4194304
        while ($true) {
            $ms = New-Object System.IO.MemoryStream
            do {
                $recvSegment = [System.ArraySegment[byte]]::new($buffer)
                $result = $ws.ReceiveAsync($recvSegment, [System.Threading.CancellationToken]::None).Result
                $ms.Write($buffer, 0, $result.Count)
            } while (-not $result.EndOfMessage)

            $respJson = [System.Text.Encoding]::UTF8.GetString($ms.ToArray())
            $parsed = ($respJson | ConvertFrom-Json)
            if ($parsed.id -eq $cmdId) {
                return $parsed
            }
        }
    }

    $js = @"
(() => {
    return {
        url: window.location.href,
        title: document.title,
        breadcrumbsBar: document.querySelector('.breadcrumbs-bar') ? document.querySelector('.breadcrumbs-bar').outerHTML : null
    };
})()
"@

    $eval = Send-Cdp "Runtime.evaluate" @{ expression = $js; returnByValue = $true }
    Write-Output ($eval.result.result.value | Format-List | Out-String)
} finally {
    try { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "done", [System.Threading.CancellationToken]::None).Wait() } catch {}
    Stop-Process -Id $chromeProc.Id -Force -ErrorAction SilentlyContinue
    Remove-Item $tempProfile -Recurse -Force -ErrorAction SilentlyContinue
}
