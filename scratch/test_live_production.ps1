param([int]$CdpPort = 9887)
$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_live_test_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$chromeProcess = Start-Process -FilePath $chromePath -ArgumentList @(
    "--remote-debugging-port=$CdpPort",
    "--user-data-dir=$tempProfile",
    "--no-first-run",
    "--no-default-browser-check",
    "--disable-background-networking",
    "--headless=new",
    "https://dailycalchubs.com/saudi-remittance-calculator/"
) -PassThru

Start-Sleep -Seconds 3

try {
    $targetsJson = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json"
    $pageTarget = $targetsJson | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    $wsUri = [System.Uri]::new($pageTarget.webSocketDebuggerUrl)
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync($wsUri, [System.Threading.CancellationToken]::None).Wait()

    $cmdId = 400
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

    Eval "document.documentElement.setAttribute('data-theme', 'dark'); localStorage.setItem('theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 500

    $liveData = Eval @"
    (() => {
        const rows = Array.from(document.querySelectorAll('table.provider-table tbody tr'));
        return rows.map(tr => {
            const name = tr.querySelector('.provider-name-cell strong')?.innerText?.trim() || '';
            const td = tr.querySelector('.provider-cell-speed');
            const span = td ? td.querySelector('span') : null;
            const target = span || td;
            return {
                name,
                text: td ? td.innerText.trim() : '',
                color: target ? window.getComputedStyle(target).color : '',
                bg: td ? window.getComputedStyle(td).backgroundColor : '',
                fs: target ? window.getComputedStyle(target).fontSize : '',
                html: td ? td.innerHTML : ''
            };
        });
    })()
"@
    Write-Output "=== LIVE PRODUCTION DARK MODE SPEED CELLS ==="
    $liveData | ConvertTo-Json -Depth 3 | Write-Output

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
