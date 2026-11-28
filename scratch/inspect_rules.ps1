# Inspect CSS rules on opt0 and opt1 in Dark Mode
$serverProcess = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port 8091" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
$tempProfile = Join-Path $env:TEMP ("chrome_qa_fee_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null
$targetUrl = "http://localhost:8091/saudi-remittance-calculator/remittance-fee/"

$chromeProcess = Start-Process -FilePath $chromePath -ArgumentList @(
    "--remote-debugging-port=9865",
    "--user-data-dir=$tempProfile",
    "--headless=new",
    $targetUrl
) -PassThru

Start-Sleep -Seconds 3

try {
    $targets = Invoke-RestMethod -Uri "http://localhost:9865/json"
    $pageTarget = $targets | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    $wsUrl = $pageTarget.webSocketDebuggerUrl
    $ws = New-Object System.Net.WebSockets.ClientWebSocket
    $ws.ConnectAsync([System.Uri]::new($wsUrl), [System.Threading.CancellationToken]::None).Wait()

    $script:cmdId = 100
    function Send-Cmd ($method, $params = @{}) {
        $script:cmdId++
        $currentId = $script:cmdId
        $msg = @{ id = $currentId; method = $method; params = $params } | ConvertTo-Json -Compress
        $b = [System.Text.Encoding]::UTF8.GetBytes($msg)
        $ws.SendAsync([System.ArraySegment[byte]]::new($b), [System.Net.WebSockets.WebSocketMessageType]::Text, $true, [System.Threading.CancellationToken]::None).Wait()
        
        $buf = New-Object byte[] 1048576
        while ($true) {
            $ms = New-Object System.IO.MemoryStream
            do {
                $r = $ws.ReceiveAsync([System.ArraySegment[byte]]::new($buf), [System.Threading.CancellationToken]::None).Result
                $ms.Write($buf, 0, $r.Count)
            } while (-not $r.EndOfMessage)
            $resp = [System.Text.Encoding]::UTF8.GetString($ms.ToArray()) | ConvertFrom-Json
            if ($resp.id -eq $currentId) { return $resp }
        }
    }

    Send-Cmd "Runtime.enable" | Out-Null
    $res = Send-Cmd "Runtime.evaluate" -params @{
        expression = @"
(() => {
    document.documentElement.setAttribute('data-theme', 'dark');
    const opt0 = document.querySelector('.custom-fee-option.selected');
    const opt1 = document.querySelectorAll('.custom-fee-option')[1];
    return {
        htmlThemeAttr: document.documentElement.getAttribute('data-theme'),
        opt0Class: opt0.className,
        opt0ComputedBg: window.getComputedStyle(opt0).backgroundColor,
        opt0ComputedColor: window.getComputedStyle(opt0).color,
        opt1Class: opt1.className,
        opt1ComputedBg: window.getComputedStyle(opt1).backgroundColor,
        opt1ComputedColor: window.getComputedStyle(opt1).color
    };
})()
"@
        returnByValue = $true
    }
    Write-Output ($res.result.result.value | ConvertTo-Json)
} finally {
    if ($chromeProcess) { Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue }
    if ($serverProcess) { Stop-Process -Id $serverProcess.Id -Force -ErrorAction SilentlyContinue }
    if (Test-Path $tempProfile) { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue }
}
