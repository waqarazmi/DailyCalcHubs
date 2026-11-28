param([int]$HttpPort = 8089, [int]$CdpPort = 9897)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"

# Kill existing processes on ports
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

# Start local HTTP server
$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_cat_audit_" + [System.Guid]::NewGuid().ToString("N"))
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

    function Capture-Screen($fileName, $clipSelector = $null) {
        $filePath = Join-Path $artifactDir $fileName
        $params = @{ format = "png" }
        if ($clipSelector) {
            $clipJs = @"
(() => {
    const el = document.querySelector('$clipSelector');
    if (!el) return null;
    const r = el.getBoundingClientRect();
    return { x: Math.max(0, r.x), y: Math.max(0, r.y), width: r.width, height: r.height, scale: 1 };
})()
"@
            $clip = Exec-Js $clipJs
            if ($clip -and $clip.width -gt 0 -and $clip.height -gt 0) {
                $params.clip = $clip
            }
        }
        $shot = Send-Cmd "Page.captureScreenshot" $params
        if ($shot.result.data) {
            [System.IO.File]::WriteAllBytes($filePath, [System.Convert]::FromBase64String($shot.result.data))
            Write-Output "Captured: $fileName ($(([System.IO.FileInfo]$filePath).Length) bytes)"
        }
    }

    $allPagesToAudit = @(
        # 16 Iqama Pages
        @{ url = "/saudi-iqama-calculator/"; cat = "iqama"; isHub = $true; lang = "en" },
        @{ url = "/saudi-iqama-calculator/dependent-fee/"; cat = "iqama"; isHub = $false; lang = "en" },
        @{ url = "/saudi-iqama-calculator/family-dependent-cost/"; cat = "iqama"; isHub = $false; lang = "en" },
        @{ url = "/saudi-iqama-calculator/iqama-cost/"; cat = "iqama"; isHub = $false; lang = "en" },
        @{ url = "/saudi-iqama-calculator/maktab-amal/"; cat = "iqama"; isHub = $false; lang = "en" },
        @{ url = "/saudi-iqama-calculator/renewal-fee/"; cat = "iqama"; isHub = $false; lang = "en" },
        @{ url = "/saudi-iqama-calculator/renewal-guide/"; cat = "iqama"; isHub = $false; lang = "en" },
        @{ url = "/saudi-iqama-calculator/work-permit/"; cat = "iqama"; isHub = $false; lang = "en" },
        @{ url = "/ar/saudi-iqama-calculator/"; cat = "iqama"; isHub = $true; lang = "ar" },
        @{ url = "/ar/saudi-iqama-calculator/dependent-fee/"; cat = "iqama"; isHub = $false; lang = "ar" },
        @{ url = "/ar/saudi-iqama-calculator/family-dependent-cost/"; cat = "iqama"; isHub = $false; lang = "ar" },
        @{ url = "/ar/saudi-iqama-calculator/iqama-cost/"; cat = "iqama"; isHub = $false; lang = "ar" },
        @{ url = "/ar/saudi-iqama-calculator/maktab-amal/"; cat = "iqama"; isHub = $false; lang = "ar" },
        @{ url = "/ar/saudi-iqama-calculator/renewal-fee/"; cat = "iqama"; isHub = $false; lang = "ar" },
        @{ url = "/ar/saudi-iqama-calculator/renewal-guide/"; cat = "iqama"; isHub = $false; lang = "ar" },
        @{ url = "/ar/saudi-iqama-calculator/work-permit/"; cat = "iqama"; isHub = $false; lang = "ar" },

        # Representative Other Category Hubs & Tools
        # Remittance
        @{ url = "/saudi-remittance-calculator/"; cat = "remittance"; isHub = $true; lang = "en" },
        @{ url = "/saudi-remittance-calculator/remittance-fee/"; cat = "remittance"; isHub = $false; lang = "en" },
        @{ url = "/guides/"; cat = "remittance"; isHub = $false; lang = "en" },
        @{ url = "/ar/saudi-remittance-calculator/"; cat = "remittance"; isHub = $true; lang = "ar" },
        @{ url = "/ar/saudi-remittance-calculator/remittance-fee/"; cat = "remittance"; isHub = $false; lang = "ar" },
        @{ url = "/ar/guides/"; cat = "remittance"; isHub = $false; lang = "ar" },

        # Salary
        @{ url = "/saudi-salary-calculator/"; cat = "salary"; isHub = $true; lang = "en" },
        @{ url = "/saudi-salary-calculator/eosb/"; cat = "salary"; isHub = $false; lang = "en" },
        @{ url = "/ar/saudi-salary-calculator/"; cat = "salary"; isHub = $true; lang = "ar" },
        @{ url = "/ar/saudi-salary-calculator/eosb/"; cat = "salary"; isHub = $false; lang = "ar" },

        # Everyday
        @{ url = "/everyday-smart-calculator/"; cat = "everyday"; isHub = $true; lang = "en" },
        @{ url = "/everyday-smart-calculator/discount-calculator/"; cat = "everyday"; isHub = $false; lang = "en" },
        @{ url = "/ar/everyday-smart-calculator/"; cat = "everyday"; isHub = $true; lang = "ar" },
        @{ url = "/ar/everyday-smart-calculator/discount-calculator/"; cat = "everyday"; isHub = $false; lang = "ar" },

        # Shariah SIP
        @{ url = "/shariah-sip-calculator/"; cat = "sip"; isHub = $true; lang = "en" },
        @{ url = "/shariah-sip-calculator/sip-calculator/"; cat = "sip"; isHub = $false; lang = "en" },
        @{ url = "/ar/shariah-sip-calculator/"; cat = "sip"; isHub = $true; lang = "ar" },
        @{ url = "/ar/shariah-sip-calculator/sip-calculator/"; cat = "sip"; isHub = $false; lang = "ar" },

        # Travel
        @{ url = "/travel-booking-calculator/"; cat = "travel"; isHub = $true; lang = "en" },
        @{ url = "/travel-booking-calculator/flight-cost/"; cat = "travel"; isHub = $false; lang = "en" },
        @{ url = "/ar/travel-booking-calculator/"; cat = "travel"; isHub = $true; lang = "ar" },
        @{ url = "/ar/travel-booking-calculator/flight-cost/"; cat = "travel"; isHub = $false; lang = "ar" },

        # Excluded Pages (Should NOT have current category dropdown)
        @{ url = "/"; cat = "home"; isHub = $true; lang = "en" },
        @{ url = "/ar/"; cat = "home"; isHub = $true; lang = "ar" },
        @{ url = "/prayer-times/"; cat = "prayer"; isHub = $true; lang = "en" },
        @{ url = "/ar/prayer-times/"; cat = "prayer"; isHub = $true; lang = "ar" },
        @{ url = "/about/"; cat = "about"; isHub = $true; lang = "en" },
        @{ url = "/ar/about/"; cat = "about"; isHub = $true; lang = "ar" },
        @{ url = "/contact/"; cat = "about"; isHub = $false; lang = "en" },
        @{ url = "/ar/contact/"; cat = "about"; isHub = $false; lang = "ar" }
    )

    $pageAuditResults = @()

    foreach ($pg in $allPagesToAudit) {
        $fullUrl = "http://localhost:$HttpPort" + $pg.url
        Write-Output "Auditing: $($pg.url) ($($pg.cat), $($pg.lang))"

        # 1. Desktop Light Mode
        Set-Viewport 1280 800
        [void](Send-Cmd "Page.navigate" @{ url = $fullUrl })
        Start-Sleep -Milliseconds 800 # Allow DOMContentLoaded + sync nav hydration

        $diagScript = @"
(() => {
    const rawPath = window.location.pathname;
    const catDropdown = document.getElementById('currentCategoryDropdown');
    const catBtn = document.getElementById('currentCategoryBtn');
    const catMenu = document.getElementById('currentCategoryMenu');
    const aboutDropdown = document.getElementById('aboutUsDropdown');
    const exploreDropdown = document.getElementById('exploreToolsDropdown');

    const result = {
        url: window.location.pathname,
        hasDropdown: !!catDropdown,
        dropdownInDom: catDropdown ? (catDropdown.parentNode ? catDropdown.parentNode.tagName + '.' + catDropdown.parentNode.className : 'orphan') : null,
        hasBtn: !!catBtn,
        btnClasses: catBtn ? catBtn.className : null,
        btnActive: catBtn ? catBtn.classList.contains('active') : false,
        btnText: catBtn ? (catBtn.querySelector('span') ? catBtn.querySelector('span').textContent.trim() : catBtn.textContent.trim()) : null,
        btnStyles: null,
        afterStyles: null,
        menuLinksCount: 0,
        activeMenuLinks: [],
        aboutBtnActive: false,
        aboutHubActive: false
    };

    if (catBtn) {
        const s = window.getComputedStyle(catBtn);
        result.btnStyles = {
            color: s.color,
            fontWeight: s.fontWeight,
            display: s.display,
            visibility: s.visibility,
            opacity: s.opacity,
            position: s.position,
            borderBottom: s.borderBottom
        };
        const aft = window.getComputedStyle(catBtn, '::after');
        result.afterStyles = {
            content: aft.content,
            background: aft.background || aft.backgroundColor,
            position: aft.position,
            bottom: aft.bottom,
            height: aft.height,
            width: aft.width,
            display: aft.display
        };
    }

    if (catMenu) {
        const links = Array.from(catMenu.querySelectorAll('.category-dropdown-link'));
        result.menuLinksCount = links.length;
        links.forEach(l => {
            if (l.classList.contains('active') || l.getAttribute('aria-current') === 'page') {
                result.activeMenuLinks.push({
                    href: l.getAttribute('href'),
                    text: l.textContent.trim(),
                    hasActiveCls: l.classList.contains('active'),
                    ariaCurrent: l.getAttribute('aria-current')
                });
            }
        });
    }

    if (aboutDropdown) {
        const aboutHub = aboutDropdown.querySelector('.about-hub-link');
        const aboutBtn = aboutDropdown.querySelector('.nav-dropdown-btn');
        result.aboutHubActive = aboutHub ? aboutHub.classList.contains('active') : false;
        result.aboutBtnActive = aboutBtn ? aboutBtn.classList.contains('active') : false;
    }

    return result;
})()
"@
        $diag = Exec-Js $diagScript

        # Check Night Mode
        Exec-Js "document.documentElement.setAttribute('data-theme', 'dark')"
        Start-Sleep -Milliseconds 200
        $darkDiagScript = @"
(() => {
    const catBtn = document.getElementById('currentCategoryBtn');
    if (!catBtn) return null;
    const s = window.getComputedStyle(catBtn);
    const aft = window.getComputedStyle(catBtn, '::after');
    return {
        color: s.color,
        fontWeight: s.fontWeight,
        afterBg: aft.background || aft.backgroundColor
    };
})()
"@
        $darkDiag = Exec-Js $darkDiagScript

        # Reset theme
        Exec-Js "document.documentElement.removeAttribute('data-theme')"

        # Check Mobile Viewport (390x844)
        Set-Viewport 390 844
        Start-Sleep -Milliseconds 300
        $mobileDiagScript = @"
(() => {
    const catDropdown = document.getElementById('currentCategoryDropdown');
    const desktopNavVisible = catDropdown ? (window.getComputedStyle(catDropdown).display !== 'none') : false;
    
    // Check mobile drawer
    const accItems = Array.from(document.querySelectorAll('.mobile-accordion-item'));
    let activeAcc = null;
    accItems.forEach(item => {
        if (item.classList.contains('active')) {
            const h = item.querySelector('.mobile-accordion-header span');
            activeAcc = {
                cat: item.getAttribute('data-cat'),
                title: h ? h.textContent.trim() : null,
                isExpanded: item.querySelector('.mobile-accordion-header').getAttribute('aria-expanded')
            };
        }
    });

    const activeLinks = [];
    document.querySelectorAll('.mobile-acc-tool-link.active').forEach(l => {
        activeLinks.push({
            href: l.getAttribute('href'),
            text: l.textContent.trim()
        });
    });

    return {
        desktopDropdownHidden: !desktopNavVisible,
        activeAccordion: activeAcc,
        activeMobileLinks: activeLinks
    };
})()
"@
        $mobileDiag = Exec-Js $mobileDiagScript

        # Reset viewport
        Set-Viewport 1280 800

        $entry = @{
            page = $pg
            desktop = $diag
            darkDesktop = $darkDiag
            mobile = $mobileDiag
        }
        $pageAuditResults += $entry
    }

    # Save complete raw results
    $jsonOut = $pageAuditResults | ConvertTo-Json -Depth 10
    $jsonOut | Out-File -FilePath (Join-Path $artifactDir "audit_category_highlight_results.json") -Encoding utf8
    Write-Output "Saved audit_category_highlight_results.json"

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Stop-Process -Id $server.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
