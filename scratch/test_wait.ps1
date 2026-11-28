param([int]$CdpPort = 9989)
$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_test_wait_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$chromeProcess = Start-Process -FilePath $chromePath -ArgumentList @(
    "--remote-debugging-port=$CdpPort",
    "--user-data-dir=$tempProfile",
    "--no-first-run",
    "--no-default-browser-check",
    "--disable-background-networking",
    "--headless=new"
) -PassThru

Start-Sleep -Seconds 2

try {
    $targetsJson = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json"
    $pageTarget = $targetsJson | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    $wsUri = [System.Uri]::new($pageTarget.webSocketDebuggerUrl)
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync($wsUri, [System.Threading.CancellationToken]::None).Wait()

    $cmdId = 11000
    function Send-Cmd($method, $params = @{}) {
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
            $p = [System.Text.Encoding]::UTF8.GetString($ms.ToArray()) | ConvertFrom-Json
            if ($p.id -eq $id) { return $p }
        }
    }

    Send-Cmd "Page.enable" | Out-Null

    function Eval-Script($code) {
        $evalRes = Send-Cmd "Runtime.evaluate" @{ expression = $code; returnByValue = $true }
        if ($evalRes.result -and $evalRes.result.result -and $evalRes.result.result.value) {
            return $evalRes.result.result.value
        } elseif ($evalRes.result -and $evalRes.result.value) {
            return $evalRes.result.value
        }
        return $evalRes
    }

    Send-Cmd "Page.navigate" @{ url = "https://dailycalchubs.com/ar/saudi-iqama-calculator/?duration=6" } | Out-Null
    Start-Sleep -Seconds 2

    $initial = Eval-Script @"
(() => {
    return {
        url: window.location.href,
        headerHref: document.querySelector('.header-right-actions .lang-switch-btn').getAttribute('href'),
        sel: document.getElementById('iqamaDuration').value
    };
})()
"@
    Write-Host "Initial: $($initial | ConvertTo-Json -Compress)"

    Eval-Script "document.querySelector('.header-right-actions .lang-switch-btn').click();" | Out-Null
    
    # Wait properly for navigation to settle
    $settled = $false
    for ($w = 0; $w -lt 20; $w++) {
        Start-Sleep -Milliseconds 400
        $check = Eval-Script @"
(() => {
    return {
        ready: document.readyState,
        url: window.location.href,
        search: window.location.search,
        sel: document.getElementById('iqamaDuration') ? document.getElementById('iqamaDuration').value : null,
        total: document.getElementById('resGrandTotal') ? document.getElementById('resGrandTotal').innerText.trim() : null
    };
})()
"@
        if ($check.url -like "*dailycalchubs.com/saudi-iqama-calculator/?duration=6" -and $check.ready -eq "complete") {
            $settled = $true
            Write-Host "Settled at step $w : $($check | ConvertTo-Json -Compress)"
            break
        }
    }

    if (-not $settled) {
        Write-Host "Last check: $($check | ConvertTo-Json -Compress)"
    }
}
finally {
    try { $ws.Dispose() } catch {}
    try { $chromeProcess.Kill() } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
