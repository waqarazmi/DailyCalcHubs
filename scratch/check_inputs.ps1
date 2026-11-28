param([int]$HttpPort = 8089, [int]$CdpPort = 9899)
$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}
$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_chk_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 2000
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
    [void](Send-Cmd "Runtime.enable")

    function Exec-Js($script) {
        $res = Send-Cmd "Runtime.evaluate" @{ expression = $script; returnByValue = $true; awaitPromise = $true }
        if ($res.result.result.value) { return $res.result.result.value }
        if ($res.result.value) { return $res.result.value }
        return $res
    }

    # Navigate to English
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/shariah-sip-calculator/" })
    Start-Sleep -Seconds 2
    [void](Exec-Js "document.documentElement.setAttribute('data-theme', 'dark');")
    Start-Sleep -Milliseconds 500

    $enDetails = Exec-Js @'
(() => {
    function getCss(sel) {
        const el = document.querySelector(sel);
        if (!el) return null;
        const cs = window.getComputedStyle(el);
        return {
            sel,
            bg: cs.backgroundColor,
            color: cs.color,
            border: cs.borderColor,
            display: cs.display
        };
    }
    return {
        inputAddons: getCss('.mini-input-addons'),
        inputAddonSpan: getCss('.mini-input-addons span'),
        calcInput: getCss('.mini-calc-input'),
        formLabel: getCss('.mini-form-label'),
        printBtn: getCss('.btn-action-print'),
        whatsappBtn: getCss('.btn-action-whatsapp'),
        hubHero: getCss('.hub-hero'),
        hubPill: getCss('.hub-pill')
    };
})()
'@

    # Navigate to Arabic
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/ar/shariah-sip-calculator/" })
    Start-Sleep -Seconds 2
    [void](Exec-Js "document.documentElement.setAttribute('data-theme', 'dark');")
    Start-Sleep -Milliseconds 500

    $arDetails = Exec-Js @'
(() => {
    function getCss(sel) {
        const el = document.querySelector(sel);
        if (!el) return null;
        const cs = window.getComputedStyle(el);
        return {
            sel,
            bg: cs.backgroundColor,
            color: cs.color,
            border: cs.borderColor,
            display: cs.display
        };
    }
    return {
        inputWrap: getCss('.calc-input-wrap'),
        input: getCss('.calc-input-wrap input'),
        groupLabel: getCss('.calc-input-group label'),
        helperText: getCss('div[style*="font-size:11.5px"]'),
        disclaimerBox: getCss('.shariah-disclaimer-box'),
        printBtn: getCss('.btn-action-print'),
        whatsappBtn: getCss('.btn-action-whatsapp'),
        hubHero: getCss('.hub-hero'),
        hubPill: getCss('.hub-pill')
    };
})()
'@

    Write-Output "=== ENGLISH INPUT / ELEMENT DETAILS IN DARK MODE ==="
    $enDetails | ConvertTo-Json -Depth 5
    Write-Output "=== ARABIC INPUT / ELEMENT DETAILS IN DARK MODE ==="
    $arDetails | ConvertTo-Json -Depth 5

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait() }
    if ($chromeProcess) { Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue }
    if ($server) { Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue }
    if ($tempProfile -and (Test-Path $tempProfile)) { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue }
}
