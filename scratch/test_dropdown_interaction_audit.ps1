param([int]$HttpPort = 8089, [int]$CdpPort = 9897)
$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_inter_audit_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 800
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

    [void](Send-Cmd "Page.enable")
    [void](Send-Cmd "DOM.enable")
    [void](Send-Cmd "Runtime.enable")

    function Exec-Js($script) {
        $res = Send-Cmd "Runtime.evaluate" @{
            expression = $script
            returnByValue = $true
            awaitPromise = $true
        }
        if ($res.result.result.value) { return $res.result.result.value }
        if ($res.result.value) { return $res.result.value }
        return $res
    }

    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/ar/saudi-iqama-calculator/" })
    Start-Sleep -Seconds 2

    # Test changing workerType and inspect DOM states
    $testResults = Exec-Js @'
(() => {
    const results = [];
    const wType = document.getElementById('workerType');
    const maktabGroup = document.getElementById('maktabAmalGroup');
    const grandTotal = document.getElementById('resGrandTotal');
    const maktabFee = document.getElementById('resMaktabFee');

    // State 1: Private (Default)
    wType.value = "private";
    calculateHubIqama();
    results.push({
        state: 'private',
        maktabDisplay: window.getComputedStyle(maktabGroup).display,
        maktabVisible: maktabGroup.offsetParent !== null,
        grandTotal: grandTotal.innerText.trim(),
        maktabFee: maktabFee.innerText.trim()
    });

    // State 2: Domestic
    wType.value = "domestic";
    calculateHubIqama();
    results.push({
        state: 'domestic',
        maktabDisplay: window.getComputedStyle(maktabGroup).display,
        maktabVisible: maktabGroup.offsetParent !== null,
        grandTotal: grandTotal.innerText.trim(),
        maktabFee: maktabFee.innerText.trim()
    });

    // State 3: Small business
    wType.value = "small_business";
    calculateHubIqama();
    results.push({
        state: 'small_business',
        maktabDisplay: window.getComputedStyle(maktabGroup).display,
        maktabVisible: maktabGroup.offsetParent !== null,
        grandTotal: grandTotal.innerText.trim(),
        maktabFee: maktabFee.innerText.trim()
    });

    // State 4: Back to private with 700 rate
    wType.value = "private";
    document.getElementById('maktabCategory').value = "700";
    calculateHubIqama();
    results.push({
        state: 'private_700',
        maktabDisplay: window.getComputedStyle(maktabGroup).display,
        maktabVisible: maktabGroup.offsetParent !== null,
        grandTotal: grandTotal.innerText.trim(),
        maktabFee: maktabFee.innerText.trim()
    });

    return results;
})()
'@

    Write-Host "Dropdown Interaction & Calculation Dependency Results:"
    $testResults | Format-Table -AutoSize
    $testResults | ConvertTo-Json | Set-Content -Path "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\dropdown_interaction_test.json" -Encoding UTF8

} finally {
    try {
        if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
            $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait(2000)
        }
    } catch {}
    if ($chromeProcess -and -not $chromeProcess.HasExited) { $chromeProcess.Kill() }
    if ($server -and -not $server.HasExited) { $server.Kill() }
    if (Test-Path $tempProfile) { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue }
}
