param([int]$HttpPort = 8089, [int]$CdpPort = 9898)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"

# Kill existing processes
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

# Start local HTTP server
$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_shot_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 1000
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

    function Set-Viewport($width, $height) {
        [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{
            width = $width
            height = $height
            deviceScaleFactor = 2
            mobile = ($width -lt 600)
        })
    }

    function Capture-Element($fileName, $selector) {
        $filePath = Join-Path $artifactDir $fileName
        $clipJs = @"
(() => {
    const el = document.querySelector('$selector');
    if (!el) return null;
    const r = el.getBoundingClientRect();
    return { x: Math.max(0, r.x), y: Math.max(0, r.y), width: r.width, height: r.height, scale: 1 };
})()
"@
        $clip = Exec-Js $clipJs
        $params = @{ format = "png" }
        if ($clip -and $clip.width -gt 0 -and $clip.height -gt 0) {
            $params.clip = $clip
        }
        $shot = Send-Cmd "Page.captureScreenshot" $params
        if ($shot.result.data) {
            [System.IO.File]::WriteAllBytes($filePath, [System.Convert]::FromBase64String($shot.result.data))
            Write-Output "Saved: $fileName"
        }
    }

    function Capture-Viewport($fileName) {
        $filePath = Join-Path $artifactDir $fileName
        $shot = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
        if ($shot.result.data) {
            [System.IO.File]::WriteAllBytes($filePath, [System.Convert]::FromBase64String($shot.result.data))
            Write-Output "Saved: $fileName"
        }
    }

    # 1. Desktop Light: English Iqama Hub Header
    Set-Viewport 1280 800
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/saudi-iqama-calculator/" })
    Start-Sleep -Milliseconds 800
    Capture-Element "audit_header_en_hub_light.png" ".site-header"

    # Open Category Dropdown on English Hub
    Exec-Js "document.getElementById('currentCategoryBtn').click()"
    Start-Sleep -Milliseconds 200
    Capture-Viewport "audit_dropdown_en_hub_open_light.png"

    # 2. Desktop Light: English Iqama Child Tool Header (/dependent-fee/)
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/saudi-iqama-calculator/dependent-fee/" })
    Start-Sleep -Milliseconds 800
    Capture-Element "audit_header_en_tool_light.png" ".site-header"

    # Open Category Dropdown on English Child Tool
    Exec-Js "document.getElementById('currentCategoryBtn').click()"
    Start-Sleep -Milliseconds 200
    Capture-Viewport "audit_dropdown_en_tool_open_light.png"

    # 3. Desktop Dark: English Iqama Child Tool Header
    Exec-Js "document.documentElement.setAttribute('data-theme', 'dark')"
    Start-Sleep -Milliseconds 200
    Capture-Element "audit_header_en_tool_dark.png" ".site-header"
    Capture-Viewport "audit_dropdown_en_tool_open_dark.png"

    # 4. Desktop Light: Arabic Iqama Hub Header
    Exec-Js "document.documentElement.removeAttribute('data-theme')"
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/ar/saudi-iqama-calculator/" })
    Start-Sleep -Milliseconds 800
    Capture-Element "audit_header_ar_hub_light.png" ".site-header"

    # Open Category Dropdown on Arabic Hub
    Exec-Js "document.getElementById('currentCategoryBtn').click()"
    Start-Sleep -Milliseconds 200
    Capture-Viewport "audit_dropdown_ar_hub_open_light.png"

    # 5. Desktop Light: Arabic Iqama Child Tool Header (/dependent-fee/)
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/ar/saudi-iqama-calculator/dependent-fee/" })
    Start-Sleep -Milliseconds 800
    Capture-Element "audit_header_ar_tool_light.png" ".site-header"

    # Open Category Dropdown on Arabic Child Tool
    Exec-Js "document.getElementById('currentCategoryBtn').click()"
    Start-Sleep -Milliseconds 200
    Capture-Viewport "audit_dropdown_ar_tool_open_light.png"

    # 6. Desktop Dark: Arabic Iqama Child Tool Header
    Exec-Js "document.documentElement.setAttribute('data-theme', 'dark')"
    Start-Sleep -Milliseconds 200
    Capture-Element "audit_header_ar_tool_dark.png" ".site-header"
    Capture-Viewport "audit_dropdown_ar_tool_open_dark.png"

    # 7. Mobile Viewport (390x844): English Child Tool with Drawer Open
    Exec-Js "document.documentElement.removeAttribute('data-theme')"
    Set-Viewport 390 844
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/saudi-iqama-calculator/dependent-fee/" })
    Start-Sleep -Milliseconds 800
    # Open mobile menu drawer
    Exec-Js "document.getElementById('mobileMenuBtn').click()"
    Start-Sleep -Milliseconds 300
    Capture-Viewport "audit_mobile_en_tool_drawer_light.png"

    # 8. Mobile Viewport (390x844): Arabic Child Tool with Drawer Open
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/ar/saudi-iqama-calculator/dependent-fee/" })
    Start-Sleep -Milliseconds 800
    Exec-Js "document.getElementById('mobileMenuBtn').click()"
    Start-Sleep -Milliseconds 300
    Capture-Viewport "audit_mobile_ar_tool_drawer_light.png"

    Write-Output "All screenshots captured successfully!"

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Stop-Process -Id $server.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
