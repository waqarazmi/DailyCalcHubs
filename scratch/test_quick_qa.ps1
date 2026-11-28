param([int]$HttpPort = 8089, [int]$CdpPort = 9903)
$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}
$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_test_syntax_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 6000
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
    [void](Send-Cmd "Network.setBlockedURLs" @{ urls = @("*google-analytics.com*", "*googletagmanager.com*", "*googlesyndication.com*") })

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

    # 1. Test English Iqama Hub
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/saudi-iqama-calculator/" })
    Start-Sleep -Milliseconds 600

    $hubTest = Exec-Js @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    const activeLink = links.find(l => l.classList.contains('active'));
    
    // Check mobile
    const mobAcc = document.querySelector('.mobile-accordion-item[data-cat="iqama"]');
    const mobLinks = Array.from(mobAcc ? mobAcc.querySelectorAll('.mobile-acc-tool-link') : []);
    const activeMobLink = mobLinks.find(l => l.classList.contains('active'));

    return {
        btnText: catBtn ? catBtn.textContent.trim() : null,
        btnActive: catBtn ? catBtn.classList.contains('active') : false,
        totalLinks: links.length,
        firstLinkText: links.length > 0 ? links[0].textContent.trim() : null,
        firstLinkHref: links.length > 0 ? links[0].getAttribute('href') : null,
        activeLinkText: activeLink ? activeLink.textContent.trim() : null,
        activeLinkHref: activeLink ? activeLink.getAttribute('href') : null,
        mobTotalLinks: mobLinks.length,
        mobFirstLinkText: mobLinks.length > 0 ? mobLinks[0].textContent.trim() : null,
        mobActiveLinkText: activeMobLink ? activeMobLink.textContent.trim() : null
    };
})()
"@

    Write-Output "=== English Iqama Hub Results ==="
    Write-Output ($hubTest | ConvertTo-Json)

    # 2. Test English Iqama Child Tool (/dependent-fee/)
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/saudi-iqama-calculator/dependent-fee/" })
    Start-Sleep -Milliseconds 600

    $childTest = Exec-Js @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    const activeLink = links.find(l => l.classList.contains('active'));

    return {
        btnText: catBtn ? catBtn.textContent.trim() : null,
        btnActive: catBtn ? catBtn.classList.contains('active') : false,
        firstLinkText: links.length > 0 ? links[0].textContent.trim() : null,
        firstLinkActive: links.length > 0 ? links[0].classList.contains('active') : false,
        activeLinkText: activeLink ? activeLink.textContent.trim() : null,
        activeLinkHref: activeLink ? activeLink.getAttribute('href') : null
    };
})()
"@

    Write-Output "=== English Iqama Child Tool Results ==="
    Write-Output ($childTest | ConvertTo-Json)

    # 3. Test Arabic Iqama Hub
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/ar/saudi-iqama-calculator/" })
    Start-Sleep -Milliseconds 600

    $arHubTest = Exec-Js @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    const activeLink = links.find(l => l.classList.contains('active'));

    return {
        btnText: catBtn ? catBtn.textContent.trim() : null,
        btnActive: catBtn ? catBtn.classList.contains('active') : false,
        firstLinkText: links.length > 0 ? links[0].textContent.trim() : null,
        firstLinkHref: links.length > 0 ? links[0].getAttribute('href') : null,
        activeLinkText: activeLink ? activeLink.textContent.trim() : null,
        activeLinkHref: activeLink ? activeLink.getAttribute('href') : null
    };
})()
"@

    Write-Output "=== Arabic Iqama Hub Results ==="
    Write-Output ($arHubTest | ConvertTo-Json)

    # 4. Test Duration Tab Switching on English Iqama Hub
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/saudi-iqama-calculator/" })
    Start-Sleep -Milliseconds 600

    # Simulate clicking "3 Months" button
    Exec-Js @"
(() => {
    const btn = Array.from(document.querySelectorAll('.amount-chip-btn')).find(b => b.textContent.includes('3 Months'));
    if (btn) btn.click();
})()
"@
    Start-Sleep -Milliseconds 200

    $dur3Test = Exec-Js @"
(() => {
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    const activeLink = links.find(l => l.classList.contains('active'));
    
    const mobAcc = document.querySelector('.mobile-accordion-item[data-cat="iqama"]');
    const mobLinks = Array.from(mobAcc ? mobAcc.querySelectorAll('.mobile-acc-tool-link') : []);
    const activeMobLink = mobLinks.find(l => l.classList.contains('active'));

    return {
        clicked: '3 Months',
        desktopActiveText: activeLink ? activeLink.textContent.trim() : null,
        desktopActiveHref: activeLink ? activeLink.getAttribute('href') : null,
        mobileActiveText: activeMobLink ? activeMobLink.textContent.trim() : null
    };
})()
"@

    Write-Output "=== Duration 3 Click Sync Results ==="
    Write-Output ($dur3Test | ConvertTo-Json)

    # Simulate clicking "6 Months" button
    Exec-Js @"
(() => {
    const btn = Array.from(document.querySelectorAll('.amount-chip-btn')).find(b => b.textContent.includes('6 Months'));
    if (btn) btn.click();
})()
"@
    Start-Sleep -Milliseconds 200

    $dur6Test = Exec-Js @"
(() => {
    const menu = document.getElementById('currentCategoryMenu');
    const links = Array.from(menu ? menu.querySelectorAll('.category-dropdown-link') : []);
    const activeLink = links.find(l => l.classList.contains('active'));
    return {
        clicked: '6 Months',
        desktopActiveText: activeLink ? activeLink.textContent.trim() : null,
        desktopActiveHref: activeLink ? activeLink.getAttribute('href') : null
    };
})()
"@

    Write-Output "=== Duration 6 Click Sync Results ==="
    Write-Output ($dur6Test | ConvertTo-Json)

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Stop-Process -Id $server.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
