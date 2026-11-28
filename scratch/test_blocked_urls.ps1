param([int]$HttpPort = 8089, [int]$CdpPort = 9902)
$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}
$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_block_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$chromeProcess = Start-Process -FilePath $chromePath -ArgumentList @(
    "--remote-debugging-port=$CdpPort",
    "--user-data-dir=$tempProfile",
    "--headless=new"
) -PassThru

Start-Sleep -Seconds 2

try {
    $targetsJson = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json"
    $pageTarget = $targetsJson | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    $wsUri = [System.Uri]::new($pageTarget.webSocketDebuggerUrl)
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync($wsUri, [System.Threading.CancellationToken]::None).Wait()

    $cmdId = 5000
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
    [void](Send-Cmd "Network.enable")
    # Block external google analytics / ads so local offline doesn't hang
    [void](Send-Cmd "Network.setBlockedURLs" @{ urls = @("*google-analytics.com*", "*googletagmanager.com*", "*googlesyndication.com*", "*doubleclick.net*") })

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

    $urls = @(
        "/saudi-iqama-calculator/",
        "/saudi-iqama-calculator/?duration=3",
        "/saudi-iqama-calculator/?duration=6",
        "/saudi-iqama-calculator/?duration=12"
    )

    foreach ($u in $urls) {
        [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort" + $u })
        Start-Sleep -Milliseconds 600

        $res = Exec-Js @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const activeLinks = [];
    if (menu) {
        menu.querySelectorAll('.category-dropdown-link.active').forEach(l => {
            activeLinks.push(l.getAttribute('href'));
        });
    }
    return {
        readyState: document.readyState,
        hasDropdown: !!document.getElementById('currentCategoryDropdown'),
        btnActive: catBtn ? catBtn.classList.contains('active') : false,
        btnText: catBtn ? catBtn.textContent.trim() : null,
        activeLinks: activeLinks
    };
})()
"@
        Write-Output "URL: $u | ReadyState: $($res.readyState) | HasDropdown: $($res.hasDropdown) | BtnActive: $($res.btnActive) | ActiveLinks: $($res.activeLinks -join ', ')"
    }

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Stop-Process -Id $server.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
