param([int]$CdpPort = 9884)
$ErrorActionPreference = "Stop"

try {
    Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force
} catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_remit_test_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$chromeProcess = Start-Process -FilePath $chromePath -ArgumentList @(
    "--remote-debugging-port=$CdpPort",
    "--user-data-dir=$tempProfile",
    "--no-first-run",
    "--no-default-browser-check",
    "--disable-background-networking",
    "--headless=new",
    "https://dailycalchubs.com/saudi-remittance-calculator/remittance-fee/"
) -PassThru

Start-Sleep -Seconds 3

try {
    $targetsJson = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json"
    $pageTarget = $targetsJson | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    $wsUri = [System.Uri]::new($pageTarget.webSocketDebuggerUrl)
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync($wsUri, [System.Threading.CancellationToken]::None).Wait()

    $cmdId = 100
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

    Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 390; height = 844; deviceScaleFactor = 2.0; mobile = $true } | Out-Null
    Start-Sleep -Seconds 2

    $res = Eval @"
(() => {
    const btn = document.getElementById('mobileMenuBtn');
    if (!btn) return { error: 'No mobileMenuBtn' };
    btn.click();
    
    const items = Array.from(document.querySelectorAll('.mobile-accordion-item')).map(item => {
        const cat = item.getAttribute('data-cat');
        const header = item.querySelector('.mobile-accordion-header');
        const title = header ? header.querySelector('.mobile-acc-title')?.innerText?.trim() : '';
        const isActive = item.classList.contains('active');
        const ariaExpanded = header ? header.getAttribute('aria-expanded') : null;
        const body = item.querySelector('.mobile-accordion-body');
        const display = body ? window.getComputedStyle(body).display : 'none';
        const activeLinks = Array.from(item.querySelectorAll('.mobile-acc-tool-link.active')).map(a => a.getAttribute('href'));
        return { cat, title, isActive, ariaExpanded, display, activeLinks };
    });
    return items;
})()
"@
    Write-Output "=== REMITTANCE FEE ACCORDION STATUS ==="
    $res | ConvertTo-Json -Depth 4 | Write-Output

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
