param([int]$HttpPort = 8089, [int]$CdpPort = 9886)
$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}
$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_speed_test3_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$chromeProcess = Start-Process -FilePath $chromePath -ArgumentList @(
    "--remote-debugging-port=$CdpPort",
    "--user-data-dir=$tempProfile",
    "--no-first-run",
    "--no-default-browser-check",
    "--disable-background-networking",
    "--headless=new",
    "http://localhost:$HttpPort/ar/saudi-remittance-calculator/remittance-comparison/"
) -PassThru

Start-Sleep -Seconds 2

try {
    $targetsJson = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json"
    $pageTarget = $targetsJson | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    $wsUri = [System.Uri]::new($pageTarget.webSocketDebuggerUrl)
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync($wsUri, [System.Threading.CancellationToken]::None).Wait()

    $cmdId = 300
    function Send-Cmd($method, $params = @{}) {
        $script:cmdId++
        $id = $script:cmdId
        $msg = @{ id = $id; method = $method; params = $params } | ConvertTo-Json -Compress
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
            $p = [System.Text.Encoding]::UTF8.GetString($ms.ToArray()) | ConvertFrom-Json
            if ($p.id -eq $id) { return $p }
        }
    }

    function Eval($expr) {
        $r = Send-Cmd "Runtime.evaluate" @{ expression = $expr; returnByValue = $true; awaitPromise = $true }
        if ($r.result -and $r.result.result) { return $r.result.result.value }
        return $null
    }

    foreach ($mode in @("light", "dark")) {
        Eval "document.documentElement.setAttribute('data-theme', '$mode'); localStorage.setItem('theme', '$mode');" | Out-Null
        Start-Sleep -Milliseconds 300

        $res = Eval @"
        (() => {
            const rows = Array.from(document.querySelectorAll('table.provider-table tbody tr'));
            return rows.map(tr => {
                const name = tr.querySelector('.provider-name-cell strong')?.innerText?.trim() || '';
                const tds = Array.from(tr.querySelectorAll('td'));
                const speedTd = tds[4]; // 5th column
                const span = speedTd ? speedTd.querySelector('span') : null;
                const target = span || speedTd;
                const color = target ? window.getComputedStyle(target).color : '';
                const bg = speedTd ? window.getComputedStyle(speedTd).backgroundColor : '';
                const text = speedTd ? speedTd.innerText.trim() : '';
                const fs = target ? window.getComputedStyle(target).fontSize : '';
                return { name, text, color, bg, fs, hasSpan: !!span };
            });
        })()
"@
        Write-Output "=== MODE: $mode ==="
        $res | ConvertTo-Json -Depth 3 | Write-Output
    }

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
    try { Stop-Process -Id $server.Id -Force } catch {}
}
