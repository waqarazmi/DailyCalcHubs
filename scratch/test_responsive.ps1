param(
    [int]$port = 15682,
    [int]$cdpPort = 9992
)

# 1. Start Server
$serverProc = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File scratch/server_runner.ps1 -port $port" -PassThru
Start-Sleep -Seconds 2

# 2. Start Chrome
$tempProfile = Join-Path $env:TEMP ("chrome_resp_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null
$chromeProc = Start-Process "C:\Program Files\Google\Chrome\Application\chrome.exe" -ArgumentList @(
    "--remote-debugging-port=$cdpPort",
    "--user-data-dir=$tempProfile",
    "--headless=new",
    "about:blank"
) -PassThru
Start-Sleep -Seconds 2

try {
    $targets = Invoke-RestMethod "http://localhost:$cdpPort/json"
    $page = $targets | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync([System.Uri]::new($page.webSocketDebuggerUrl), [System.Threading.CancellationToken]::None).Wait()

    $cmdId = 0
    function Send-Cmd($method, $params = @{}) {
        $script:cmdId++
        $id = $script:cmdId
        $msg = @{ id = $id; method = $method; params = $params } | ConvertTo-Json -Compress -Depth 10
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
            $str = [System.Text.Encoding]::UTF8.GetString($ms.ToArray())
            $json = $str | ConvertFrom-Json
            if ($json.id -eq $id) { return $json }
        }
    }

    function Eval-Js($expr) {
        $evalRes = Send-Cmd "Runtime.evaluate" @{ expression = $expr; returnByValue = $true }
        if ($evalRes.result -and $evalRes.result.result -and ($evalRes.result.result.value -ne $null)) {
            return $evalRes.result.result.value
        } elseif ($evalRes.result -and ($evalRes.result.value -ne $null)) {
            return $evalRes.result.value
        }
        return $null
    }

    Send-Cmd "Page.enable" | Out-Null
    Send-Cmd "Runtime.enable" | Out-Null

    Send-Cmd "Page.navigate" @{ url = "http://localhost:$port/contact/" } | Out-Null
    Start-Sleep -Seconds 2

    # Inject Success Card
    Eval-Js @'
(() => {
  const statusBox = document.getElementById('formStatusMsg');
  statusBox.className = 'form-status success';
  statusBox.innerHTML = `
    <div class="status-badge-row">
      <div><i class="fas fa-circle-check"></i> <strong>Message received successfully.</strong></div>
      <span class="ticket-id-tag">Ticket: DCH-20261109-1234</span>
    </div>
    <p style="margin-bottom: 8px;">Thank you for contacting DailyCalcHubs. An automatic confirmation has been dispatched immediately to your email (<strong>test@example.com</strong>).</p>
    <p style="margin-bottom: 0;">We aim to respond within 1 business day.</p>
  `;
  statusBox.style.display = 'block';
})()
'@ | Out-Null

    $viewports = @(
        @{ width = 1440; height = 900; name = "Desktop_1440" },
        @{ width = 1280; height = 800; name = "Desktop_1280" },
        @{ width = 390;  height = 844; name = "Mobile_390_iPhone12" },
        @{ width = 375;  height = 667; name = "Mobile_375_iPhoneSE" },
        @{ width = 360;  height = 740; name = "Mobile_360_Galaxy" }
    )

    $results = @{}
    foreach ($vp in $viewports) {
        Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = $vp.width; height = $vp.height; deviceScaleFactor = 1; mobile = ($vp.width -lt 768) } | Out-Null
        Start-Sleep -Milliseconds 300

        $m = Eval-Js @'
(() => {
  const header = document.querySelector('.site-header');
  const statusBox = document.getElementById('formStatusMsg');
  const headerHeight = header ? header.offsetHeight : 71;
  const targetOffset = headerHeight + 24;
  const boxRect = statusBox.getBoundingClientRect();
  const targetY = boxRect.top + window.pageYOffset - targetOffset;
  window.scrollTo({ top: Math.max(0, targetY), behavior: 'instant' });

  const finalRect = statusBox.getBoundingClientRect();
  const titleRect = statusBox.querySelector('.status-badge-row strong').getBoundingClientRect();
  const ticketRect = statusBox.querySelector('.ticket-id-tag').getBoundingClientRect();

  return {
    viewportWidth: window.innerWidth,
    viewportHeight: window.innerHeight,
    headerHeight,
    targetOffset,
    statusBoxTop: finalRect.top,
    clearanceAboveHeader: finalRect.top - headerHeight,
    isBoxBelowHeader: (finalRect.top >= headerHeight),
    titleTop: titleRect.top,
    isTitleVisible: (titleRect.top >= headerHeight),
    ticketTop: ticketRect.top,
    isTicketVisible: (ticketRect.top >= headerHeight)
  };
})()
'@
        $results[$vp.name] = $m
    }

    Write-Output "RESPONSIVE_RESULTS:"
    Write-Output ($results | ConvertTo-Json -Depth 4)

} finally {
    try { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "", [System.Threading.CancellationToken]::None).Wait() } catch {}
    Stop-Process -Id $chromeProc.Id -Force -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force $tempProfile -ErrorAction SilentlyContinue
    try { $null = Invoke-WebRequest -Uri "http://localhost:$port/quit" -UseBasicParsing -TimeoutSec 2 } catch {}
    if (-not $serverProc.HasExited) { Stop-Process -Id $serverProc.Id -Force }
}
