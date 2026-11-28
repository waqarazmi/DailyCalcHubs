param([int]$CdpPort = 9956)
$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_drawer_dark_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 7000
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
    Send-Cmd "DOM.enable" | Out-Null
    Send-Cmd "CSS.enable" | Out-Null

    Send-Cmd "Emulation.setDeviceMetricsOverride" @{
        width = 390
        height = 844
        deviceScaleFactor = 1
        mobile = $true
    } | Out-Null

    Send-Cmd "Page.navigate" @{ url = "https://dailycalchubs.com/saudi-iqama-calculator/" } | Out-Null
    Start-Sleep -Milliseconds 800

    Send-Cmd "Runtime.evaluate" @{
        expression = "document.documentElement.setAttribute('data-theme', 'dark'); localStorage.setItem('theme', 'dark');"
    } | Out-Null
    Start-Sleep -Milliseconds 200

    Send-Cmd "Runtime.evaluate" @{
        expression = "document.getElementById('mobileMenuBtn').click();"
    } | Out-Null
    Start-Sleep -Milliseconds 400

    $evalRes = Send-Cmd "Runtime.evaluate" @{
        expression = @"
(() => {
    const btn = document.querySelector('.mobile-nav-footer .lang-switch-btn');
    const style = window.getComputedStyle(btn);
    const icon = btn.querySelector('i');
    const iconStyle = window.getComputedStyle(icon);
    return {
        bg: style.backgroundColor,
        color: style.color,
        borderColor: style.borderColor,
        iconColor: iconStyle.color
    };
})()
"@
        returnByValue = $true
    }

    $res = $evalRes.result.result.value
    Write-Host "Drawer Dark Results: $($res | ConvertTo-Json -Compress)"

    $artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
    $ssPath = Join-Path $artifactDir "lang_toggle_Live_EN_Mobile_Drawer_Dark.png"
    $ssRes = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    if ($ssRes.result -and $ssRes.result.data) {
        [System.IO.File]::WriteAllBytes($ssPath, [System.Convert]::FromBase64String($ssRes.result.data))
        Write-Host "Saved screenshot: $ssPath"
    }
}
finally {
    try { $ws.Dispose() } catch {}
    try { $chromeProcess.Kill() } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
