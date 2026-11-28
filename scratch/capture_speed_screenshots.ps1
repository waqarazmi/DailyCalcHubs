param([int]$HttpPort = 8089, [int]$CdpPort = 9888)
$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}
$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_snap_" + [System.Guid]::NewGuid().ToString("N"))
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

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"

try {
    $targetsJson = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json"
    $pageTarget = $targetsJson | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    $wsUri = [System.Uri]::new($pageTarget.webSocketDebuggerUrl)
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync($wsUri, [System.Threading.CancellationToken]::None).Wait()

    $cmdId = 500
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

    function Eval($expr) {
        $r = Send-Cmd "Runtime.evaluate" @{ expression = $expr; returnByValue = $true; awaitPromise = $true }
        if ($r.result -and $r.result.result) { return $r.result.result.value }
        return $null
    }

    Send-Cmd "Page.enable" | Out-Null
    Send-Cmd "DOM.enable" | Out-Null

    # 1. Desktop EN Hub - Light & Dark
    Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/saudi-remittance-calculator/" } | Out-Null
    Start-Sleep -Seconds 2

    Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 1280; height = 900; deviceScaleFactor = 2.0; mobile = $false } | Out-Null

    # Light Mode Screenshot
    Eval "document.documentElement.setAttribute('data-theme', 'light'); localStorage.setItem('theme', 'light');" | Out-Null
    Start-Sleep -Milliseconds 400
    $rect = Eval @"
    (() => {
        const el = document.querySelector('.provider-table-card') || document.querySelector('table.provider-table');
        if (!el) return null;
        const r = el.getBoundingClientRect();
        return { x: r.x, y: r.y + window.scrollY, width: r.width, height: Math.min(r.height, 600) };
    })()
"@
    if ($rect) {
        $shot = Send-Cmd "Page.captureScreenshot" @{
            format = "png"
            clip = @{ x = $rect.x; y = $rect.y; width = $rect.width; height = $rect.height; scale = 1 }
        }
        [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "remittance_speed_desktop_light.png"), [System.Convert]::FromBase64String($shot.result.data))
    }

    # Dark Mode Screenshot
    Eval "document.documentElement.setAttribute('data-theme', 'dark'); localStorage.setItem('theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 400
    if ($rect) {
        $shot = Send-Cmd "Page.captureScreenshot" @{
            format = "png"
            clip = @{ x = $rect.x; y = $rect.y; width = $rect.width; height = $rect.height; scale = 1 }
        }
        [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "remittance_speed_desktop_dark.png"), [System.Convert]::FromBase64String($shot.result.data))
    }

    # 2. Mobile EN Hub - Dark Mode
    Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 390; height = 844; deviceScaleFactor = 2.0; mobile = $true } | Out-Null
    Start-Sleep -Milliseconds 400
    $mRect = Eval @"
    (() => {
        const el = document.querySelector('.provider-table-card') || document.querySelector('table.provider-table');
        if (!el) return null;
        const r = el.getBoundingClientRect();
        return { x: r.x, y: r.y + window.scrollY, width: r.width, height: Math.min(r.height, 700) };
    })()
"@
    if ($mRect) {
        $shot = Send-Cmd "Page.captureScreenshot" @{
            format = "png"
            clip = @{ x = $mRect.x; y = $mRect.y; width = $mRect.width; height = $mRect.height; scale = 1 }
        }
        [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "remittance_speed_mobile_dark.png"), [System.Convert]::FromBase64String($shot.result.data))
    }

    # 3. Arabic Hub - Dark Mode
    Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/ar/saudi-remittance-calculator/" } | Out-Null
    Start-Sleep -Seconds 2
    Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 1280; height = 900; deviceScaleFactor = 2.0; mobile = $false } | Out-Null
    Eval "document.documentElement.setAttribute('data-theme', 'dark'); localStorage.setItem('theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 400
    $arRect = Eval @"
    (() => {
        const el = document.querySelector('.provider-table-card') || document.querySelector('table.provider-table');
        if (!el) return null;
        const r = el.getBoundingClientRect();
        return { x: r.x, y: r.y + window.scrollY, width: r.width, height: Math.min(r.height, 600) };
    })()
"@
    if ($arRect) {
        $shot = Send-Cmd "Page.captureScreenshot" @{
            format = "png"
            clip = @{ x = $arRect.x; y = $arRect.y; width = $arRect.width; height = $arRect.height; scale = 1 }
        }
        [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "remittance_speed_ar_desktop_dark.png"), [System.Convert]::FromBase64String($shot.result.data))
    }

    Write-Output "Screenshots captured successfully to artifact directory."

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
    try { Stop-Process -Id $server.Id -Force } catch {}
}
