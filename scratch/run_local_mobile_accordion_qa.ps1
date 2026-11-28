param(
    [int]$HttpPort = 8089,
    [int]$CdpPort = 9887,
    [string]$ArtifactsDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
)

$ErrorActionPreference = "Stop"

# 1. Kill any existing instances
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}
try { Get-Process -Name "powershell" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*http_server.ps1*" } | Stop-Process -Force } catch {}

# 2. Start HTTP server
$serverProcess = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

# 3. Launch Chrome
$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_local_mob_qa_" + [System.Guid]::NewGuid().ToString("N"))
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

function Send-Cmd($ws, $method, $params = @{}) {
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

function Eval($ws, $expr) {
    $r = Send-Cmd $ws "Runtime.evaluate" @{ expression = $expr; returnByValue = $true; awaitPromise = $true }
    if ($r.result -and $r.result.result) { return $r.result.result.value }
    return $null
}

function Capture-Screenshot($ws, $outputPath) {
    $res = Send-Cmd $ws "Page.captureScreenshot" @{ format = "png" }
    if ($res.result -and $res.result.data) {
        $bytes = [System.Convert]::FromBase64String($res.result.data)
        [System.IO.File]::WriteAllBytes($outputPath, $bytes)
        Write-Output "Saved screenshot: $outputPath"
    }
}

try {
    $targetsJson = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json"
    $pageTarget = $targetsJson | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    $wsUri = [System.Uri]::new($pageTarget.webSocketDebuggerUrl)
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync($wsUri, [System.Threading.CancellationToken]::None).Wait()

    Send-Cmd $ws "Page.enable" | Out-Null
    Send-Cmd $ws "Runtime.enable" | Out-Null
    Send-Cmd $ws "DOM.enable" | Out-Null
    Send-Cmd $ws "CSS.enable" | Out-Null

    # Set mobile viewport 390x844
    Send-Cmd $ws "Emulation.setDeviceMetricsOverride" @{ width = 390; height = 844; deviceScaleFactor = 2.0; mobile = $true } | Out-Null

    $pages = @(
        @{ Key = "about"; Path = "/about/"; Lang = "en"; Type = "hub"; ExpActiveChild = $null },
        @{ Key = "contact"; Path = "/contact/"; Lang = "en"; Type = "child"; ExpActiveChild = "/contact/" },
        @{ Key = "disclaimer"; Path = "/disclaimer/"; Lang = "en"; Type = "child"; ExpActiveChild = "/disclaimer/" },
        @{ Key = "privacy-policy"; Path = "/privacy-policy/"; Lang = "en"; Type = "child"; ExpActiveChild = "/privacy-policy/" },
        @{ Key = "terms"; Path = "/terms/"; Lang = "en"; Type = "child"; ExpActiveChild = "/terms/" },
        @{ Key = "ar-about"; Path = "/ar/about/"; Lang = "ar"; Type = "hub"; ExpActiveChild = $null },
        @{ Key = "ar-contact"; Path = "/ar/contact/"; Lang = "ar"; Type = "child"; ExpActiveChild = "/ar/contact/" },
        @{ Key = "ar-disclaimer"; Path = "/ar/disclaimer/"; Lang = "ar"; Type = "child"; ExpActiveChild = "/ar/disclaimer/" },
        @{ Key = "ar-privacy-policy"; Path = "/ar/privacy-policy/"; Lang = "ar"; Type = "child"; ExpActiveChild = "/ar/privacy-policy/" },
        @{ Key = "ar-terms"; Path = "/ar/terms/"; Lang = "ar"; Type = "child"; ExpActiveChild = "/ar/terms/" }
    )

    $testJs = @"
(() => {
    const btn = document.getElementById('mobileMenuBtn');
    if (!btn) return { error: 'No mobileMenuBtn' };
    
    // Open hamburger menu if not open
    const drawer = document.querySelector('.mobile-nav-drawer');
    const isInitiallyOpen = drawer && (drawer.classList.contains('open') || drawer.classList.contains('active'));
    if (!isInitiallyOpen) {
        btn.click();
    }

    const aboutItem = document.querySelector('.mobile-accordion-item[data-cat="about"]');
    if (!aboutItem) return { error: 'No about accordion item' };

    const header = aboutItem.querySelector('.mobile-accordion-header');
    const title = header?.querySelector('.mobile-acc-title')?.innerText?.trim();
    const isItemActive = aboutItem.classList.contains('active');
    const ariaExpanded = header ? header.getAttribute('aria-expanded') : null;
    const body = aboutItem.querySelector('.mobile-accordion-body');
    const bodyDisplay = body ? window.getComputedStyle(body).display : 'none';
    const isExpanded = (bodyDisplay !== 'none');

    const allLinks = Array.from(aboutItem.querySelectorAll('.mobile-acc-tool-link')).map(l => ({
        href: l.getAttribute('href'),
        text: l.innerText.trim(),
        isActive: l.classList.contains('active'),
        ariaCurrent: l.getAttribute('aria-current')
    }));

    const activeLink = allLinks.find(l => l.isActive);

    return {
        menuOpened: true,
        title: title,
        isItemActive: isItemActive,
        ariaExpanded: ariaExpanded,
        isExpanded: isExpanded,
        bodyDisplay: bodyDisplay,
        totalLinks: allLinks.length,
        links: allLinks,
        activeLinkHref: activeLink ? activeLink.href : null,
        activeLinkText: activeLink ? activeLink.text : null
    };
})()
"@

    $results = @{
        Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:sszzz")
        LightModeResults = @{}
        NightModeResults = @{}
        Regressions = @{}
    }

    Write-Output "=========================================================="
    Write-Output "--- 1. LOCAL QA: LIGHT MODE (390x844 Mobile Viewport) ---"
    Write-Output "=========================================================="

    foreach ($p in $pages) {
        $url = "http://localhost:$HttpPort" + $p.Path + "?t=" + [System.Guid]::NewGuid().ToString("N")
        Send-Cmd $ws "Page.navigate" @{ url = $url } | Out-Null
        Start-Sleep -Seconds 2

        # Set theme light
        Eval $ws "document.documentElement.setAttribute('data-theme', 'light'); localStorage.setItem('dch_theme', 'light');" | Out-Null
        Start-Sleep -Milliseconds 200

        $rep = Eval $ws $testJs
        $passActive = $rep.isItemActive -eq $true
        $passExpand = $rep.isExpanded -eq $true -and $rep.ariaExpanded -eq "true"
        $passCount = $rep.totalLinks -eq 4
        $passChild = if ($p.ExpActiveChild) { $rep.activeLinkHref -eq $p.ExpActiveChild } else { $rep.activeLinkHref -eq $null }

        $passed = $passActive -and $passExpand -and $passCount -and $passChild
        Write-Output ("[" + $p.Key + "] " + $p.Path + " -> Active: " + $rep.isItemActive + ", Expanded: " + $rep.isExpanded + ", Links: " + $rep.totalLinks + ", ActiveChild: " + $rep.activeLinkHref + " -> PASS: " + $passed)
        
        $results.LightModeResults[$p.Key] = @{
            Path = $p.Path
            Title = $rep.title
            Passed = $passed
            IsActive = $rep.isItemActive
            IsExpanded = $rep.isExpanded
            AriaExpanded = $rep.ariaExpanded
            LinksCount = $rep.totalLinks
            ActiveChildHref = $rep.activeLinkHref
            ActiveChildText = $rep.activeLinkText
        }

        # Capture screenshots for contact and ar-contact
        if ($p.Key -eq "contact") {
            Capture-Screenshot $ws (Join-Path $ArtifactsDir "qa_mob_acc_en_contact_light.png")
        } elseif ($p.Key -eq "ar-contact") {
            Capture-Screenshot $ws (Join-Path $ArtifactsDir "qa_mob_acc_ar_contact_light.png")
        }
    }

    Write-Output "`n=========================================================="
    Write-Output "--- 2. LOCAL QA: NIGHT MODE (390x844 Mobile Viewport) ---"
    Write-Output "=========================================================="

    foreach ($p in $pages) {
        $url = "http://localhost:$HttpPort" + $p.Path + "?t=" + [System.Guid]::NewGuid().ToString("N")
        Send-Cmd $ws "Page.navigate" @{ url = $url } | Out-Null
        Start-Sleep -Seconds 2

        # Set theme dark
        Eval $ws "document.documentElement.setAttribute('data-theme', 'dark'); localStorage.setItem('dch_theme', 'dark');" | Out-Null
        Start-Sleep -Milliseconds 200

        $rep = Eval $ws $testJs
        $passActive = $rep.isItemActive -eq $true
        $passExpand = $rep.isExpanded -eq $true -and $rep.ariaExpanded -eq "true"
        $passCount = $rep.totalLinks -eq 4
        $passChild = if ($p.ExpActiveChild) { $rep.activeLinkHref -eq $p.ExpActiveChild } else { $rep.activeLinkHref -eq $null }

        $passed = $passActive -and $passExpand -and $passCount -and $passChild
        Write-Output ("[" + $p.Key + "] " + $p.Path + " -> Active: " + $rep.isItemActive + ", Expanded: " + $rep.isExpanded + ", Links: " + $rep.totalLinks + ", ActiveChild: " + $rep.activeLinkHref + " -> PASS: " + $passed)

        $results.NightModeResults[$p.Key] = @{
            Path = $p.Path
            Title = $rep.title
            Passed = $passed
            IsActive = $rep.isItemActive
            IsExpanded = $rep.isExpanded
            AriaExpanded = $rep.ariaExpanded
            LinksCount = $rep.totalLinks
            ActiveChildHref = $rep.activeLinkHref
            ActiveChildText = $rep.activeLinkText
        }

        # Capture screenshots for contact and ar-contact
        if ($p.Key -eq "contact") {
            Capture-Screenshot $ws (Join-Path $ArtifactsDir "qa_mob_acc_en_contact_dark.png")
        } elseif ($p.Key -eq "ar-contact") {
            Capture-Screenshot $ws (Join-Path $ArtifactsDir "qa_mob_acc_ar_contact_dark.png")
        }
    }

    Write-Output "`n=========================================================="
    Write-Output "--- 3. REGRESSION CHECK: OTHER CATEGORIES & DESKTOP ---"
    Write-Output "=========================================================="

    # Remittance fee page mobile test
    Send-Cmd $ws "Page.navigate" @{ url = "http://localhost:$HttpPort/saudi-remittance-calculator/remittance-fee/" } | Out-Null
    Start-Sleep -Seconds 2
    Eval $ws "document.getElementById('mobileMenuBtn')?.click();" | Out-Null
    Start-Sleep -Milliseconds 300
    $remitCheck = Eval $ws @"
(() => {
    const it = document.querySelector('.mobile-accordion-item[data-cat="remittance"]');
    const header = it?.querySelector('.mobile-accordion-header');
    const body = it?.querySelector('.mobile-accordion-body');
    const activeLink = it?.querySelector('.mobile-acc-tool-link.active')?.getAttribute('href');
    return {
        isActive: it?.classList.contains('active'),
        isExpanded: window.getComputedStyle(body).display !== 'none',
        ariaExpanded: header?.getAttribute('aria-expanded'),
        activeLink: activeLink
    };
})()
"@
    $remitPass = $remitCheck.isActive -and $remitCheck.isExpanded -and $remitCheck.activeLink -eq "/saudi-remittance-calculator/remittance-fee/"
    Write-Output ("Regression Remittance Fee -> Active: " + $remitCheck.isActive + ", Expanded: " + $remitCheck.isExpanded + ", ActiveLink: " + $remitCheck.activeLink + " -> PASS: " + $remitPass)
    $results.Regressions["RemittanceFee"] = $remitCheck

    # Salary EOSB page mobile test
    Send-Cmd $ws "Page.navigate" @{ url = "http://localhost:$HttpPort/saudi-salary-calculator/eosb/" } | Out-Null
    Start-Sleep -Seconds 2
    Eval $ws "document.getElementById('mobileMenuBtn')?.click();" | Out-Null
    Start-Sleep -Milliseconds 300
    $salaryCheck = Eval $ws @"
(() => {
    const it = document.querySelector('.mobile-accordion-item[data-cat="salary"]');
    const header = it?.querySelector('.mobile-accordion-header');
    const body = it?.querySelector('.mobile-accordion-body');
    const activeLink = it?.querySelector('.mobile-acc-tool-link.active')?.getAttribute('href');
    return {
        isActive: it?.classList.contains('active'),
        isExpanded: window.getComputedStyle(body).display !== 'none',
        ariaExpanded: header?.getAttribute('aria-expanded'),
        activeLink: activeLink
    };
})()
"@
    $salaryPass = $salaryCheck.isActive -and $salaryCheck.isExpanded -and $salaryCheck.activeLink -eq "/saudi-salary-calculator/eosb/"
    Write-Output ("Regression Salary EOSB -> Active: " + $salaryCheck.isActive + ", Expanded: " + $salaryCheck.isExpanded + ", ActiveLink: " + $salaryCheck.activeLink + " -> PASS: " + $salaryPass)
    $results.Regressions["SalaryEOSB"] = $salaryCheck

    # Desktop test
    Send-Cmd $ws "Emulation.setDeviceMetricsOverride" @{ width = 1280; height = 800; deviceScaleFactor = 1.0; mobile = $false } | Out-Null
    Send-Cmd $ws "Page.navigate" @{ url = "http://localhost:$HttpPort/contact/" } | Out-Null
    Start-Sleep -Seconds 2
    $desktopCheck = Eval $ws @"
(() => {
    const aboutDropdown = document.getElementById('aboutUsDropdown');
    const hubLink = aboutDropdown?.querySelector('.about-hub-link');
    const isParentActive = hubLink?.classList.contains('active');
    const activeLink = aboutDropdown?.querySelector('.category-dropdown-link.active')?.getAttribute('href');
    return {
        isParentActive: isParentActive,
        activeLink: activeLink
    };
})()
"@
    $desktopPass = $desktopCheck.isParentActive -and $desktopCheck.activeLink -eq "/contact/"
    Write-Output ("Regression Desktop /contact/ -> ParentActive: " + $desktopCheck.isParentActive + ", ActiveLink: " + $desktopCheck.activeLink + " -> PASS: " + $desktopPass)
    $results.Regressions["DesktopContact"] = $desktopCheck

    # Save summary JSON
    $jsonPath = Join-Path $ArtifactsDir "qa_mobile_accordion_summary.json"
    $results | ConvertTo-Json -Depth 6 | Set-Content -Path $jsonPath -Encoding UTF8
    Write-Output "`nSaved QA summary to $jsonPath"

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Stop-Process -Id $serverProcess.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
