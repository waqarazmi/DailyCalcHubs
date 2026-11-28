param([int]$CdpPort = 9977, [int]$LocalPort = 8089)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"

# Start local server
$localServerProcess = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $LocalPort" -PassThru
Start-Sleep -Seconds 2

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_iqama_ss_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 9000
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
    Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 1280; height = 850; deviceScaleFactor = 1; mobile = $false } | Out-Null

    $shots = @(
        @{ Name = "qa_iqama_en_3m"; Url = "http://localhost:$LocalPort/saudi-iqama-calculator/?duration=3"; Dark = $false },
        @{ Name = "qa_iqama_ar_3m"; Url = "http://localhost:$LocalPort/ar/saudi-iqama-calculator/?duration=3"; Dark = $false },
        @{ Name = "qa_iqama_en_6m_dark"; Url = "http://localhost:$LocalPort/saudi-iqama-calculator/?duration=6"; Dark = $true },
        @{ Name = "qa_iqama_ar_6m_dark"; Url = "http://localhost:$LocalPort/ar/saudi-iqama-calculator/?duration=6"; Dark = $true }
    )

    foreach ($s in $shots) {
        Send-Cmd "Page.navigate" @{ url = $s.Url } | Out-Null
        Start-Sleep -Milliseconds 600

        if ($s.Dark) {
            Send-Cmd "Runtime.evaluate" @{ expression = "document.documentElement.setAttribute('data-theme', 'dark');" } | Out-Null
            Start-Sleep -Milliseconds 200
        }

        $ssPath = Join-Path $artifactDir "$($s.Name).png"
        $ssRes = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
        if ($ssRes.result -and $ssRes.result.data) {
            [System.IO.File]::WriteAllBytes($ssPath, [System.Convert]::FromBase64String($ssRes.result.data))
            Write-Host "Saved screenshot: $ssPath"
        }
    }
}
finally {
    try { $ws.Dispose() } catch {}
    try { $chromeProcess.Kill() } catch {}
    try { Stop-Process -Id $localServerProcess.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
