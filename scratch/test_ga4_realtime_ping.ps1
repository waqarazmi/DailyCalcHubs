param([int]$cdpPort = 19561)

$tempProfile = Join-Path $env:TEMP ("chrome_cdp_ga4_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$chromeProc = Start-Process "C:\Program Files\Google\Chrome\Application\chrome.exe" -ArgumentList @(
    "--remote-debugging-port=$cdpPort",
    "--user-data-dir=$tempProfile",
    "--headless=new",
    "--disable-gpu",
    "--no-first-run",
    "about:blank"
) -PassThru
Start-Sleep -Seconds 2

$ws = $null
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

    Send-CDP "Network.enable" | Out-Null
    Send-CDP "Page.enable" | Out-Null

    Write-Host "`n--- DISPATCHING REAL LIVE GA4 VISIT ---" -ForegroundColor Yellow
    Send-CDP "Page.navigate" @{ url = "https://dailycalchubs.com/?utm_source=qa_test&utm_medium=live_verification" } | Out-Null
    Start-Sleep -Milliseconds 5000

    $cookiesRes = Send-CDP "Network.getCookies" @{ urls = @("https://dailycalchubs.com") }
    $gaCookie = $cookiesRes.result.cookies | Where-Object { $_.name -eq "_ga" }
    $gaProp = $cookiesRes.result.cookies | Where-Object { $_.name -like "_ga_*" }

    Write-Host "GA4 Cookie: $($gaCookie.value)"
    Write-Host "GA4 Property Cookie: $($gaProp.value)"

    # Now navigate to a calculator page to log a multi-page session
    Write-Host "`n--- DISPATCHING SECOND PAGEVIEW (SESSION LINKING) ---" -ForegroundColor Yellow
    Send-CDP "Page.navigate" @{ url = "https://dailycalchubs.com/saudi-salary-calculator/eosb/" } | Out-Null
    Start-Sleep -Milliseconds 4000

    $cookiesRes2 = Send-CDP "Network.getCookies" @{ urls = @("https://dailycalchubs.com") }
    $gaCookie2 = $cookiesRes2.result.cookies | Where-Object { $_.name -eq "_ga" }
    $gaProp2 = $cookiesRes2.result.cookies | Where-Object { $_.name -like "_ga_*" }

    Write-Host "GA4 Cookie on Page 2: $($gaCookie2.value) (Preserved: $( $gaCookie.value -eq $gaCookie2.value ))"
    Write-Host "GA4 Property Cookie on Page 2: $($gaProp2.value)"

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    if ($chromeProc -and -not $chromeProc.HasExited) {
        Stop-Process -Id $chromeProc.Id -Force -ErrorAction SilentlyContinue
    }
}
