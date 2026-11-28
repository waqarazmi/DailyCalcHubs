param([int]$CdpPort = 9886)
$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_test_fix_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$chromeProcess = Start-Process -FilePath $chromePath -ArgumentList @(
    "--remote-debugging-port=$CdpPort",
    "--user-data-dir=$tempProfile",
    "--no-first-run",
    "--no-default-browser-check",
    "--disable-background-networking",
    "--headless=new",
    "about:blank"
) -PassThru

Start-Sleep -Seconds 2

try {
    $targetsJson = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json"
    $pageTarget = $targetsJson | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    $wsUri = [System.Uri]::new($pageTarget.webSocketDebuggerUrl)
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync($wsUri, [System.Threading.CancellationToken]::None).Wait()

    $cmdId = 100
    function Send-Cmd($method, $params = @{}) {
        $script:cmdId++
        $id = $script:cmdId
        $msg = @{ id = $id; method = $method; params = $params } | ConvertTo-Json -Compress
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($msg)
        $ws.SendAsync([System.ArraySegment[byte]]::new($bytes), [System.Net.WebSockets.WebSocketMessageType]::Text, $true, [System.Threading.CancellationToken]::None).Wait()
        $buf = New-Object byte[] 2097152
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

    Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 390; height = 844; deviceScaleFactor = 2.0; mobile = $true } | Out-Null

    $urls = @(
        "https://dailycalchubs.com/about/",
        "https://dailycalchubs.com/contact/",
        "https://dailycalchubs.com/disclaimer/",
        "https://dailycalchubs.com/privacy-policy/",
        "https://dailycalchubs.com/terms/",
        "https://dailycalchubs.com/ar/about/",
        "https://dailycalchubs.com/ar/contact/",
        "https://dailycalchubs.com/ar/disclaimer/",
        "https://dailycalchubs.com/ar/privacy-policy/",
        "https://dailycalchubs.com/ar/terms/"
    )

    $testFixJs = @"
(() => {
    // 1. Simulate the proposed fix in syncActiveCategory
    const rawPath = window.location.pathname || '';
    const cleanPath = (rawPath.replace(/\/index\.html$/i, '').replace(/\/+$/, '') || '/').toLowerCase();
    const accItems = document.querySelectorAll('.mobile-accordion-item');

    const aboutPages = [
        '/about', '/contact', '/disclaimer', '/privacy-policy', '/terms',
        '/ar/about', '/ar/contact', '/ar/disclaimer', '/ar/privacy-policy', '/ar/terms'
    ];
    const isAboutPage = aboutPages.indexOf(cleanPath) !== -1;

    let targetItem = null;
    if (isAboutPage) {
        for (let i = 0; i < accItems.length; i++) {
            if (accItems[i].getAttribute('data-cat') === 'about') {
                targetItem = accItems[i];
                break;
            }
        }
    }

    accItems.forEach(item => {
        if (targetItem && item === targetItem) {
            item.classList.add('active');
            const btn = item.querySelector('.mobile-accordion-header');
            if (btn) btn.setAttribute('aria-expanded', 'true');
        } else {
            item.classList.remove('active');
            const otherBtn = item.querySelector('.mobile-accordion-header');
            if (otherBtn) otherBtn.setAttribute('aria-expanded', 'false');
        }
    });

    const aboutItem = document.querySelector('.mobile-accordion-item[data-cat="about"]');
    const header = aboutItem.querySelector('.mobile-accordion-header');
    const body = aboutItem.querySelector('.mobile-accordion-body');
    const bodyDisplay = window.getComputedStyle(body).display;
    const isExpanded = (bodyDisplay !== 'none');
    const isActive = aboutItem.classList.contains('active');
    const ariaExpanded = header.getAttribute('aria-expanded');

    const activeLinks = Array.from(aboutItem.querySelectorAll('.mobile-acc-tool-link.active')).map(a => ({
        href: a.getAttribute('href'),
        text: a.innerText.trim(),
        ariaCurrent: a.getAttribute('aria-current')
    }));

    return {
        url: cleanPath,
        isActive: isActive,
        isExpanded: isExpanded,
        ariaExpanded: ariaExpanded,
        bodyDisplay: bodyDisplay,
        activeLinksCount: activeLinks.length,
        activeLinks: activeLinks
    };
})()
"@

    foreach ($u in $urls) {
        Send-Cmd "Page.navigate" @{ url = ($u + "?t=" + [System.Guid]::NewGuid().ToString("N")) } | Out-Null
        Start-Sleep -Seconds 2

        # Click hamburger menu to trigger hydration and drawer opening
        Eval "document.getElementById('mobileMenuBtn')?.click();" | Out-Null
        Start-Sleep -Milliseconds 300

        # Run fix simulation
        $res = Eval $testFixJs
        Write-Output ("FIX TEST -> URL: " + $res.url + " | Active: " + $res.isActive + " | Expanded: " + $res.isExpanded + " (aria=" + $res.ariaExpanded + ", display=" + $res.bodyDisplay + ") | ActiveLinks: " + ($res.activeLinks | ForEach-Object { $_.href + " (" + $_.text + ")" } | Out-String).Trim())
    }

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
