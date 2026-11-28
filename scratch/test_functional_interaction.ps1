param([int]$HttpPort = 8089, [int]$CdpPort = 9890)
$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_func_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 200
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

    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/travel-booking-calculator/" })
    Start-Sleep -Seconds 2
    Exec-Js "switchTravelTab('split');" | Out-Null
    Exec-Js "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 300

    $interactionTest = Exec-Js @'
(() => {
    const results = [];
    const billInput = document.getElementById('hubSplitTotalBill');
    const peopleInput = document.getElementById('hubSplitPeople');
    const resultVal = document.getElementById('resHubPerPersonSplit');
    const grandTotal = document.getElementById('resHubSplitGrandTotal');

    // 1. Test each Bill Chip
    const billChips = Array.from(document.querySelectorAll('#tabContentSplit button[onclick^="setHubSplitBill"]'));
    billChips.forEach(btn => {
        const expected = parseInt(btn.getAttribute('onclick').match(/\d+/)[0]);
        btn.click();
        const currentBill = parseInt(billInput.value);
        const currentPeople = parseInt(peopleInput.value);
        const expectedPerPerson = (currentBill / currentPeople).toLocaleString('en-US') + ' SAR';
        results.push({
            buttonText: btn.innerText.trim(),
            expectedVal: expected,
            actualInputVal: currentBill,
            inputCorrect: currentBill === expected,
            perPersonVal: resultVal.innerText.trim(),
            expectedPerPerson: expectedPerPerson,
            calcCorrect: resultVal.innerText.trim() === expectedPerPerson
        });
    });

    // 2. Test each People Chip with fixed 6000 SAR bill
    setHubSplitBill(6000);
    const peopleChips = Array.from(document.querySelectorAll('#tabContentSplit button[onclick^="setHubSplitPeople"]'));
    peopleChips.forEach(btn => {
        const expected = parseInt(btn.getAttribute('onclick').match(/\d+/)[0]);
        btn.click();
        const currentBill = parseInt(billInput.value);
        const currentPeople = parseInt(peopleInput.value);
        const expectedPerPerson = (currentBill / currentPeople).toLocaleString('en-US') + ' SAR';
        results.push({
            buttonText: btn.innerText.trim(),
            expectedVal: expected,
            actualInputVal: currentPeople,
            inputCorrect: currentPeople === expected,
            perPersonVal: resultVal.innerText.trim(),
            expectedPerPerson: expectedPerPerson,
            calcCorrect: resultVal.innerText.trim() === expectedPerPerson
        });
    });

    return results;
})()
'@

    Write-Host "Interaction Test Results:"
    $interactionTest | Format-Table -AutoSize
    $interactionTest | ConvertTo-Json | Set-Content -Path "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\functional_interaction_verified.json" -Encoding UTF8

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
