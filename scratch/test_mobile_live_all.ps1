param(
    [int]$CdpPort = 9883
)

$ErrorActionPreference = "Stop"

try {
    Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force
} catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) {
    $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"
}
$tempProfile = Join-Path $env:TEMP ("chrome_mob_nav_audit_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$chromeProcess = Start-Process -FilePath $chromePath -ArgumentList @(
    "--remote-debugging-port=$CdpPort",
    "--user-data-dir=$tempProfile",
    "--no-first-run",
    "--no-default-browser-check",
    "--disable-background-networking",
    "--disable-sync",
    "--disable-translate",
    "--headless=new",
    "about:blank"
) -PassThru

Start-Sleep -Seconds 2

$script:cmdId = 100

function Send-CdpCommand {
    param(
        [System.Net.WebSockets.ClientWebSocket]$ws,
        [string]$method,
        [hashtable]$params = @{}
    )
    $script:cmdId++
    $currentId = $script:cmdId
    $msgObj = @{ id = $currentId; method = $method; params = $params }
    $json = $msgObj | ConvertTo-Json -Compress -Depth 10
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
    $segment = [System.ArraySegment[byte]]::new($bytes)
    $ws.SendAsync($segment, [System.Net.WebSockets.WebSocketMessageType]::Text, $true, [System.Threading.CancellationToken]::None).Wait()

    $buffer = New-Object byte[] 4194304
    while ($true) {
        $ms = New-Object System.IO.MemoryStream
        do {
            $recvSegment = [System.ArraySegment[byte]]::new($buffer)
            $result = $ws.ReceiveAsync($recvSegment, [System.Threading.CancellationToken]::None).Result
            $ms.Write($buffer, 0, $result.Count)
        } while (-not $result.EndOfMessage)

        $respJson = [System.Text.Encoding]::UTF8.GetString($ms.ToArray())
        $parsed = ($respJson | ConvertFrom-Json)
        if ($parsed.id -eq $currentId) {
            return $parsed
        }
    }
}

function Evaluate-Script {
    param(
        [System.Net.WebSockets.ClientWebSocket]$ws,
        [string]$expression
    )
    $res = Send-CdpCommand -ws $ws -method "Runtime.evaluate" -params @{
        expression = $expression
        returnByValue = $true
        awaitPromise = $true
    }
    if ($res.result -and $res.result.result) {
        return $res.result.result.value
    }
    return $null
}

try {
    $targetsJson = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json"
    $pageTarget = $targetsJson | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    $wsUri = [System.Uri]::new($pageTarget.webSocketDebuggerUrl)
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync($wsUri, [System.Threading.CancellationToken]::None).Wait()

    Send-CdpCommand -ws $ws -method "Page.enable" | Out-Null
    Send-CdpCommand -ws $ws -method "Runtime.enable" | Out-Null
    Send-CdpCommand -ws $ws -method "DOM.enable" | Out-Null
    Send-CdpCommand -ws $ws -method "CSS.enable" | Out-Null

    # Set mobile viewport 390x844
    Send-CdpCommand -ws $ws -method "Emulation.setDeviceMetricsOverride" -params @{
        width = 390
        height = 844
        deviceScaleFactor = 2.0
        mobile = $true
    } | Out-Null

    $pagesToTest = @(
        # English
        "https://dailycalchubs.com/about/",
        "https://dailycalchubs.com/contact/",
        "https://dailycalchubs.com/disclaimer/",
        "https://dailycalchubs.com/privacy-policy/",
        "https://dailycalchubs.com/terms/",
        # Arabic
        "https://dailycalchubs.com/ar/about/",
        "https://dailycalchubs.com/ar/contact/",
        "https://dailycalchubs.com/ar/disclaimer/",
        "https://dailycalchubs.com/ar/privacy-policy/",
        "https://dailycalchubs.com/ar/terms/",
        # Reference Remittance
        "https://dailycalchubs.com/saudi-remittance-calculator/remittance-fee/"
    )

    $testInspectJs = @"
(() => {
    // Click hamburger button to open drawer
    const menuBtn = document.getElementById('mobileMenuBtn');
    if (menuBtn) menuBtn.click();

    const drawer = document.querySelector('.mobile-nav-drawer');
    const drawerOpen = drawer ? (drawer.classList.contains('open') || drawer.classList.contains('active')) : false;

    const accItems = Array.from(document.querySelectorAll('.mobile-accordion-item'));
    const itemsReport = accItems.map(item => {
        const cat = item.getAttribute('data-cat') || 'unknown';
        const header = item.querySelector('.mobile-accordion-header');
        const title = header ? header.querySelector('.mobile-acc-title')?.innerText?.trim() : '';
        const isItemActive = item.classList.contains('active');
        const ariaExpanded = header ? header.getAttribute('aria-expanded') : null;
        const body = item.querySelector('.mobile-accordion-body');
        const bodyStyle = body ? window.getComputedStyle(body) : null;
        const bodyDisplay = bodyStyle ? bodyStyle.display : 'none';
        const isExpanded = (bodyDisplay !== 'none');

        const links = Array.from(item.querySelectorAll('.mobile-acc-tool-link')).map(l => ({
            href: l.getAttribute('href'),
            text: l.innerText.trim(),
            isActive: l.classList.contains('active'),
            ariaCurrent: l.getAttribute('aria-current')
        }));

        const style = window.getComputedStyle(item);
        const headerStyle = header ? window.getComputedStyle(header) : null;

        return {
            cat: cat,
            title: title,
            isItemActive: isItemActive,
            ariaExpanded: ariaExpanded,
            isExpanded: isExpanded,
            bodyDisplay: bodyDisplay,
            bgColor: style.backgroundColor,
            headerBgColor: headerStyle ? headerStyle.backgroundColor : null,
            linksCount: links.length,
            activeLinks: links.filter(l => l.isActive)
        };
    });

    return {
        url: window.location.pathname,
        drawerOpen: drawerOpen,
        items: itemsReport
    };
})()
"@

    foreach ($pageUrl in $pagesToTest) {
        Send-CdpCommand -ws $ws -method "Page.navigate" -params @{ url = ($pageUrl + "?t=" + [System.Guid]::NewGuid().ToString("N")) } | Out-Null
        Start-Sleep -Seconds 2

        $report = Evaluate-Script -ws $ws -expression $testInspectJs
        Write-Output "========================================================"
        Write-Output ("PAGE: " + $pageUrl)
        Write-Output ("Drawer Open: " + $report.drawerOpen)
        
        foreach ($it in $report.items) {
            if ($it.cat -eq 'about' -or $it.cat -eq 'remittance' -or $it.isItemActive -or $it.activeLinks.Count -gt 0) {
                Write-Output ("  Cat [" + $it.cat + "] Title: " + $it.title + " | Active: " + $it.isItemActive + " | Expanded: " + $it.isExpanded + " (aria=" + $it.ariaExpanded + ") | Links: " + $it.linksCount + " | ActiveLinks: " + ($it.activeLinks | ForEach-Object { $_.href + " (" + $_.text + ")" } | Out-String).Trim())
            }
        }
    }

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
