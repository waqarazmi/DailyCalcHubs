# Start server
$serverProc = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File scratch/http_server.ps1 -Port 8089" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) {
    $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"
}

$tempProfile = Join-Path $env:TEMP ("chrome_test_shot_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$cdpPort = 9871
$targetUrl = "http://localhost:8089/scratch/test_iqama.html"

$chromeProc = Start-Process -FilePath $chromePath -ArgumentList @(
    "--remote-debugging-port=$cdpPort",
    "--user-data-dir=$tempProfile",
    "--headless=new",
    $targetUrl
) -PassThru

Start-Sleep -Seconds 2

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

    Send-Cdp "Emulation.setDeviceMetricsOverride" @{ width = 1280; height = 800; deviceScaleFactor = 1; mobile = $false } | Out-Null
    Start-Sleep -Milliseconds 500

    $res = Send-Cdp "Page.captureScreenshot" @{ format = "png" }
    $bytes = [System.Convert]::FromBase64String($res.result.data)
    [System.IO.File]::WriteAllBytes("scratch/test_iqama_clean.png", $bytes)
    Write-Output "Screenshot saved: scratch/test_iqama_clean.png"
} finally {
    try { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "done", [System.Threading.CancellationToken]::None).Wait() } catch {}
    Stop-Process -Id $chromeProc.Id -Force -ErrorAction SilentlyContinue
    Stop-Process -Id $serverProc.Id -Force -ErrorAction SilentlyContinue
    Remove-Item $tempProfile -Recurse -Force -ErrorAction SilentlyContinue
}
