# Live Production Verification Script for About Us Navigation Correction
param(
    [int]$CdpPort = 9868,
    [string]$ArtifactsDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
)

$ErrorActionPreference = "Stop"

Write-Output "=== STARTING LIVE PRODUCTION VERIFICATION FOR ABOUT US NAVIGATION CORRECTION ==="

# 1. Kill any existing Chrome on this port
try {
    Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force
} catch {}

# 2. Launch Chrome
$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) {
    $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"
}
$tempProfile = Join-Path $env:TEMP ("chrome_live_nav_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$targetUrl = "https://dailycalchubs.com/about/"
Write-Output "Launching Chrome on port $CdpPort at $targetUrl..."

$chromeProcess = Start-Process -FilePath $chromePath -ArgumentList @(
    "--remote-debugging-port=$CdpPort",
    "--user-data-dir=$tempProfile",
    "--no-first-run",
    "--no-default-browser-check",
    "--disable-background-networking",
    "--disable-sync",
    "--disable-translate",
    "--headless=new",
    $targetUrl
) -PassThru

Start-Sleep -Seconds 3

# CDP communication setup
$script:cmdId = 200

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

function Capture-Screenshot {
    param(
        [System.Net.WebSockets.ClientWebSocket]$ws,
        [string]$outputPath
    )
    $res = Send-CdpCommand -ws $ws -method "Page.captureScreenshot" -params @{
        format = "png"
    }
    if ($res.result -and $res.result.data) {
        $bytes = [System.Convert]::FromBase64String($res.result.data)
        [System.IO.File]::WriteAllBytes($outputPath, $bytes)
        Write-Output "Saved live screenshot: $outputPath"
    }
}

function Set-Viewport {
    param(
        [System.Net.WebSockets.ClientWebSocket]$ws,
        [int]$width,
        [int]$height,
        [double]$deviceScaleFactor = 1.0,
        [bool]$isMobile = $false
    )
    Send-CdpCommand -ws $ws -method "Emulation.setDeviceMetricsOverride" -params @{
        width = $width
        height = $height
        deviceScaleFactor = $deviceScaleFactor
        mobile = $isMobile
    } | Out-Null
    Send-CdpCommand -ws $ws -method "Emulation.setVisibleSize" -params @{
        width = $width
        height = $height
    } | Out-Null
    Start-Sleep -Milliseconds 400
}

function Navigate-To {
    param(
        [System.Net.WebSockets.ClientWebSocket]$ws,
        [string]$url
    )
    Send-CdpCommand -ws $ws -method "Page.navigate" -params @{ url = $url } | Out-Null
    Start-Sleep -Seconds 3
}

try {
    # Get WebSocket Target
    $targetsJson = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json"
    $pageTarget = $targetsJson | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    if (-not $pageTarget) {
        throw "Could not find page target in Chrome CDP!"
    }

    $wsUri = [System.Uri]::new($pageTarget.webSocketDebuggerUrl)
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync($wsUri, [System.Threading.CancellationToken]::None).Wait()
    Write-Output "Connected to Live Chrome CDP target."

    Send-CdpCommand -ws $ws -method "Page.enable" | Out-Null
    Send-CdpCommand -ws $ws -method "Runtime.enable" | Out-Null
    Send-CdpCommand -ws $ws -method "DOM.enable" | Out-Null
    Send-CdpCommand -ws $ws -method "CSS.enable" | Out-Null

    $liveResults = @{
        Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:sszzz")
        CommitSha = "a5aa162f51f4655ad3c0f9f4326d21e88d25c49b"
        English = @{}
        Arabic = @{}
        LinksIntegrity = @{}
        Status = "PENDING"
    }

    # ==========================================================
    # 1. LIVE ENGLISH ABOUT US HUB NAVIGATION (https://dailycalchubs.com/about/)
    # ==========================================================
    Write-Output "`n--- VERIFYING LIVE ENGLISH ABOUT US HUB NAVIGATION ---"
    Navigate-To -ws $ws -url "https://dailycalchubs.com/about/?v=$([System.Guid]::NewGuid().ToString('N'))"

    # Desktop 1280x800 Light
    Set-Viewport -ws $ws -width 1280 -height 800 -deviceScaleFactor 1.0 -isMobile $false
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'light')" | Out-Null

    $enAuditCode = @"
    (function() {
      var dropdown = document.getElementById('aboutUsDropdown');
      var hubLink = dropdown ? dropdown.querySelector('.about-hub-link') : null;
      var arrowBtn = dropdown ? dropdown.querySelector('.about-arrow-btn') : null;
      var menu = dropdown ? dropdown.querySelector('.category-dropdown-menu') : null;
      var menuLinks = menu ? Array.from(menu.querySelectorAll('.category-dropdown-link')).map(function(a) {
        return {
          text: a.querySelector('.category-dropdown-text')?.textContent?.trim() || a.textContent.trim(),
          href: a.getAttribute('href')
        };
      }) : [];

      var megaTab = document.getElementById('tab-about');
      var megaTabTitle = megaTab ? megaTab.querySelector('.mega-cat-tab-title')?.textContent?.trim() : '';
      var megaTabCount = megaTab ? megaTab.querySelector('.mega-cat-tab-count')?.textContent?.trim() : '';
      var megaPanel = document.getElementById('panel-about');
      var megaPanelTitle = megaPanel ? megaPanel.querySelector('.mega-panel-title')?.textContent?.trim() : '';

      var breadcrumb = document.querySelector('.breadcrumbs-wrap span:last-child')?.textContent?.trim();
      var h1 = document.querySelector('.page-hero h1')?.textContent?.trim();

      var cards = Array.from(document.querySelectorAll('.institutional-card')).map(function(card) {
        return {
          title: card.querySelector('.institutional-card-title')?.textContent?.trim(),
          href: card.getAttribute('href')
        };
      });

      return {
        hasDropdown: !!dropdown,
        hubLinkText: hubLink ? hubLink.textContent.trim() : null,
        hubLinkHref: hubLink ? hubLink.getAttribute('href') : null,
        hubLinkIsActive: hubLink ? hubLink.classList.contains('active') : false,
        hasArrowBtn: !!arrowBtn,
        arrowAriaExpanded: arrowBtn ? arrowBtn.getAttribute('aria-expanded') : null,
        dropdownLinksCount: menuLinks.length,
        dropdownLinks: menuLinks,
        megaTabTitle: megaTabTitle,
        megaTabCount: megaTabCount,
        megaPanelTitle: megaPanelTitle,
        breadcrumb: breadcrumb,
        h1: h1,
        cardsCount: cards.length,
        cards: cards
      };
    })()
"@

    $enAudit = Evaluate-Script -ws $ws -expression $enAuditCode
    $liveResults.English.Audit = $enAudit

    Write-Output ("Live EN Hub Link Text: {0} (Expected: 'About Us')" -f $enAudit.hubLinkText)
    Write-Output ("Live EN Hub Link Href: {0} (Expected: '/about/')" -f $enAudit.hubLinkHref)
    Write-Output ("Live EN Dropdown Count: {0} (Expected: 4)" -f $enAudit.dropdownLinksCount)
    Write-Output ("Live EN Mega Tab Title: {0} (Expected: 'About Us')" -f $enAudit.megaTabTitle)
    Write-Output ("Live EN Cards Count: {0} (Expected: 4)" -f $enAudit.cardsCount)

    # Test Click Arrow Button to open menu
    $openMenuCode = @"
    (function() {
      var arrowBtn = document.querySelector('#aboutUsDropdown .about-arrow-btn');
      if (arrowBtn) arrowBtn.click();
      var dropdown = document.getElementById('aboutUsDropdown');
      return {
        expanded: arrowBtn ? arrowBtn.getAttribute('aria-expanded') : null,
        activeClass: dropdown ? dropdown.classList.contains('active') : false
      };
    })()
"@
    $enOpenState = Evaluate-Script -ws $ws -expression $openMenuCode
    Write-Output ("Live EN Menu Toggled Open -> Expanded: {0}, Active: {1}" -f $enOpenState.expanded, $enOpenState.activeClass)

    # Capture Desktop Light
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_en_nav_desktop_light.png")

    # Switch to Dark Mode
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'dark')" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_en_nav_desktop_night.png")

    # Mobile 390x844
    Set-Viewport -ws $ws -width 390 -height 844 -deviceScaleFactor 2.0 -isMobile $true
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'light')" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_en_nav_mobile_light.png")

    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'dark')" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_en_nav_mobile_night.png")

    # ==========================================================
    # 2. LIVE ARABIC ABOUT US HUB NAVIGATION (https://dailycalchubs.com/ar/about/)
    # ==========================================================
    Write-Output "`n--- VERIFYING LIVE ARABIC ABOUT US HUB NAVIGATION ---"
    Navigate-To -ws $ws -url "https://dailycalchubs.com/ar/about/?v=$([System.Guid]::NewGuid().ToString('N'))"

    # Desktop 1280x800 Light
    Set-Viewport -ws $ws -width 1280 -height 800 -deviceScaleFactor 1.0 -isMobile $false
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'light')" | Out-Null

    $arAuditCode = @"
    (function() {
      var dropdown = document.getElementById('aboutUsDropdown');
      var hubLink = dropdown ? dropdown.querySelector('.about-hub-link') : null;
      var arrowBtn = dropdown ? dropdown.querySelector('.about-arrow-btn') : null;
      var menu = dropdown ? dropdown.querySelector('.category-dropdown-menu') : null;
      var menuLinks = menu ? Array.from(menu.querySelectorAll('.category-dropdown-link')).map(function(a) {
        return {
          text: a.querySelector('.category-dropdown-text')?.textContent?.trim() || a.textContent.trim(),
          href: a.getAttribute('href')
        };
      }) : [];

      var megaTab = document.getElementById('tab-about');
      var megaTabTitle = megaTab ? megaTab.querySelector('.mega-cat-tab-title')?.textContent?.trim() : '';
      var megaTabCount = megaTab ? megaTab.querySelector('.mega-cat-tab-count')?.textContent?.trim() : '';
      var megaPanel = document.getElementById('panel-about');
      var megaPanelTitle = megaPanel ? megaPanel.querySelector('.mega-panel-title')?.textContent?.trim() : '';

      var mobAcc = document.querySelector('.mobile-accordion-item[data-cat="about"]');
      var mobAccTitle = mobAcc ? mobAcc.querySelector('.mobile-acc-title')?.textContent?.trim() : '';

      var breadcrumb = document.querySelector('.breadcrumbs-wrap span:last-child')?.textContent?.trim();
      var h1 = document.querySelector('.page-hero h1')?.textContent?.trim();

      var cards = Array.from(document.querySelectorAll('.institutional-card')).map(function(card) {
        return {
          title: card.querySelector('.institutional-card-title')?.textContent?.trim(),
          href: card.getAttribute('href')
        };
      });

      return {
        hasDropdown: !!dropdown,
        hubLinkText: hubLink ? hubLink.textContent.trim() : null,
        hubLinkHref: hubLink ? hubLink.getAttribute('href') : null,
        hubLinkIsActive: hubLink ? hubLink.classList.contains('active') : false,
        hasArrowBtn: !!arrowBtn,
        arrowAriaExpanded: arrowBtn ? arrowBtn.getAttribute('aria-expanded') : null,
        dropdownLinksCount: menuLinks.length,
        dropdownLinks: menuLinks,
        megaTabTitle: megaTabTitle,
        megaTabCount: megaTabCount,
        megaPanelTitle: megaPanelTitle,
        mobAccTitle: mobAccTitle,
        breadcrumb: breadcrumb,
        h1: h1,
        cardsCount: cards.length,
        cards: cards
      };
    })()
"@

    $arAudit = Evaluate-Script -ws $ws -expression $arAuditCode
    $liveResults.Arabic.Audit = $arAudit

    Write-Output ("Live AR Hub Link Text: {0} (Expected: 'من نحن')" -f $arAudit.hubLinkText)
    Write-Output ("Live AR Hub Link Href: {0} (Expected: '/ar/about/')" -f $arAudit.hubLinkHref)
    Write-Output ("Live AR Dropdown Count: {0} (Expected: 4)" -f $arAudit.dropdownLinksCount)
    Write-Output ("Live AR Mega Tab Title: {0} (Expected: 'من نحن')" -f $arAudit.megaTabTitle)
    Write-Output ("Live AR Cards Count: {0} (Expected: 4)" -f $arAudit.cardsCount)

    # Test Click Arrow Button to open menu
    $arOpenState = Evaluate-Script -ws $ws -expression $openMenuCode
    Write-Output ("Live AR Menu Toggled Open -> Expanded: {0}, Active: {1}" -f $arOpenState.expanded, $arOpenState.activeClass)

    # Capture Desktop Light
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_ar_nav_desktop_light.png")

    # Switch to Dark Mode
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'dark')" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_ar_nav_desktop_night.png")

    # Mobile 390x844
    Set-Viewport -ws $ws -width 390 -height 844 -deviceScaleFactor 2.0 -isMobile $true
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'light')" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_ar_nav_mobile_light.png")

    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'dark')" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_ar_nav_mobile_night.png")

    # ==========================================================
    # 3. VERIFY ALL 10 INSTITUTIONAL URLS LIVE ON CLOUDFLARE EDGE
    # ==========================================================
    Write-Output "`n--- VERIFYING 10 INSTITUTIONAL URLS ON LIVE PRODUCTION EDGE ---"
    $institutionalUrls = @(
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

    $allUrlsPassing = $true
    foreach ($u in $institutionalUrls) {
        try {
            $guid = [System.Guid]::NewGuid().ToString("N")
            $testUri = $u + "?v=" + $guid
            $resp = Invoke-WebRequest -Uri $testUri -UseBasicParsing -TimeoutSec 10
            $status = $resp.StatusCode
            Write-Output ("URL: {0} -> HTTP {1}" -f $u, $status)
            $liveResults.LinksIntegrity[$u] = $status
            if ($status -ne 200) { $allUrlsPassing = $false }
        } catch {
            Write-Output ("URL: {0} -> FAILED: {1}" -f $u, $_.Exception.Message)
            $liveResults.LinksIntegrity[$u] = "ERROR"
            $allUrlsPassing = $false
        }
    }

    # ==========================================================
    # 4. ASSERTION VALIDATION
    # ==========================================================
    $passed = $true
    if ($enAudit.hubLinkText -ne "About Us") { $passed = $false; Write-Output "FAIL: English hub link text is not 'About Us'" }
    if ($enAudit.hubLinkHref -ne "/about/") { $passed = $false; Write-Output "FAIL: English hub link href is not '/about/'" }
    if ($enAudit.dropdownLinksCount -ne 4) { $passed = $false; Write-Output "FAIL: English dropdown links count is not 4" }
    if ($enAudit.cardsCount -ne 4) { $passed = $false; Write-Output "FAIL: English cards count is not 4" }

    if ($arAudit.hubLinkText -ne "من نحن") { $passed = $false; Write-Output "FAIL: Arabic hub link text is not 'من نحن'" }
    if ($arAudit.hubLinkHref -ne "/ar/about/") { $passed = $false; Write-Output "FAIL: Arabic hub link href is not '/ar/about/'" }
    if ($arAudit.dropdownLinksCount -ne 4) { $passed = $false; Write-Output "FAIL: Arabic dropdown links count is not 4" }
    if ($arAudit.cardsCount -ne 4) { $passed = $false; Write-Output "FAIL: Arabic cards count is not 4" }

    if (-not $allUrlsPassing) { $passed = $false; Write-Output "FAIL: One or more institutional URLs did not return HTTP 200" }

    if ($passed) {
        $liveResults.Status = "PASS"
        Write-Output "`n=== LIVE PRODUCTION STATUS: PASS - ALL CRITERIA MET WITH 100% PRECISION ==="
    } else {
        $liveResults.Status = "FAIL"
        Write-Output "`n=== LIVE PRODUCTION STATUS: FAIL - SOME ASSERTIONS FAILED ==="
    }

    $summaryJson = $liveResults | ConvertTo-Json -Depth 10
    [System.IO.File]::WriteAllText((Join-Path $ArtifactsDir "live_production_nav_correction_summary.json"), $summaryJson, [System.Text.Encoding]::UTF8)

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        try {
            $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
        } catch {}
    }
    if ($chromeProcess -and -not $chromeProcess.HasExited) {
        $chromeProcess.Kill()
    }
    try {
        Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue
    } catch {}
}
