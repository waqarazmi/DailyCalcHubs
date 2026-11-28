# Start server
$serverProc = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File scratch/http_server.ps1 -Port 8089" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) {
    $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"
}

$tempProfile = Join-Path $env:TEMP ("chrome_test_bc_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$cdpPort = 9871
$targetUrl = "http://localhost:8089/saudi-salary-calculator/"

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

        $buffer = New-Object byte[] 65536
        $res = $ws.ReceiveAsync([System.ArraySegment[byte]]$buffer, [System.Threading.CancellationToken]::None).Result
        $respStr = [System.Text.Encoding]::UTF8.GetString($buffer, 0, $res.Count)
        return ($respStr | ConvertFrom-Json)
    }

    $js = @"
(() => {
    const bar = document.querySelector('.breadcrumbs-bar');
    const a = bar ? bar.querySelector('a') : null;
    const current = bar ? bar.querySelector('.current-crumb') : null;
    const barStyle = bar ? window.getComputedStyle(bar) : {};
    const aStyle = a ? window.getComputedStyle(a) : {};
    const cStyle = current ? window.getComputedStyle(current) : {};
    return {
        barExists: !!bar,
        position: barStyle.position,
        top: barStyle.top,
        zIndex: barStyle.zIndex,
        padding: barStyle.padding,
        fontSize: barStyle.fontSize,
        borderBottom: barStyle.borderBottom,
        backgroundColor: barStyle.backgroundColor,
        aColor: aStyle.color,
        cColor: cStyle.color,
        cFontWeight: cStyle.fontWeight
    };
})()
"@

    $eval = Send-Cdp "Runtime.evaluate" @{ expression = $js; returnByValue = $true }
    Write-Output ($eval.result.result.value | Format-List | Out-String)
} finally {
    try { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "done", [System.Threading.CancellationToken]::None).Wait() } catch {}
    Stop-Process -Id $chromeProc.Id -Force -ErrorAction SilentlyContinue
    Stop-Process -Id $serverProc.Id -Force -ErrorAction SilentlyContinue
    Remove-Item $tempProfile -Recurse -Force -ErrorAction SilentlyContinue
}
