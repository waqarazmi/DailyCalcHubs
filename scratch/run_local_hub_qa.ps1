# Local QA Script for Bilingual About Us Hub
param(
    [int]$HttpPort = 8089,
    [int]$CdpPort = 9862,
    [string]$ArtifactsDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
)

$ErrorActionPreference = "Stop"

Write-Output "=== STARTING COMPREHENSIVE LOCAL QA FOR BILINGUAL ABOUT US HUB ==="

# 1. Kill any existing instances on ports
try {
    Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force
} catch {}

# Start HTTP Server
$serverProcess = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

# 2. Launch Chrome
$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) {
    $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"
}
$tempProfile = Join-Path $env:TEMP ("chrome_qa_hub_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$targetUrl = "http://localhost:$HttpPort/about/"
Write-Output "Launching Chrome on port $CdpPort..."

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
        Write-Output "Saved screenshot: $outputPath"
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
    Start-Sleep -Seconds 2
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
    Write-Output "Connected to Chrome CDP target."

    Send-CdpCommand -ws $ws -method "Page.enable" | Out-Null
    Send-CdpCommand -ws $ws -method "Runtime.enable" | Out-Null
    Send-CdpCommand -ws $ws -method "DOM.enable" | Out-Null
    Send-CdpCommand -ws $ws -method "CSS.enable" | Out-Null

    $qaResults = @{
        Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:sszzz")
        EnglishHub = @{}
        ArabicHub = @{}
        LinksIntegrity = @{}
        Status = "PENDING"
    }

    # ==========================================================
    # 1. TEST ENGLISH ABOUT US HUB (/about/)
    # ==========================================================
    Write-Output "`n--- TESTING ENGLISH ABOUT US HUB ---"
    Navigate-To -ws $ws -url "http://localhost:$HttpPort/about/"

    # Desktop 1280x800
    Set-Viewport -ws $ws -width 1280 -height 800 -deviceScaleFactor 1.0 -isMobile $false

    # Evaluate English Hub Elements
    $enAuditCode = @"
    (function() {
      var title = document.title;
      var metaDesc = document.querySelector('meta[name="description"]')?.getAttribute('content');
      var ogTitle = document.querySelector('meta[property="og:title"]')?.getAttribute('content');
      var breadcrumb = document.querySelector('.breadcrumbs-wrap')?.textContent.trim().replace(/\s+/g, ' ');
      var heroBadge = document.querySelector('.badge-pill')?.textContent.trim();
      var heroH1 = document.querySelector('.page-hero h1')?.textContent.trim();
      
      // Header dropdown
      var dropdownBtn = document.querySelector('#aboutUsDropdown .nav-dropdown-btn');
      var dropdownLabel = dropdownBtn?.querySelector('span')?.textContent.trim();
      var dropdownLinks = Array.from(document.querySelectorAll('#aboutUsDropdown .category-dropdown-link')).map(function(a) {
        return {
          href: a.getAttribute('href'),
          text: a.querySelector('.category-dropdown-text')?.textContent.trim(),
          isActive: a.classList.contains('active')
        };
      });

      // Mega Menu about tab
      var megaAboutTab = document.querySelector('.mega-cat-tab[data-cat="about"] .mega-cat-tab-title')?.textContent.trim();
      var megaAboutPanelTitle = document.querySelector('#panel-about .mega-panel-title')?.textContent.trim();

      // Mobile Accordion item title
      var mobAccTitle = document.querySelector('.mobile-accordion-item[data-cat="about"] .mobile-acc-title')?.textContent.trim();

      // 4 Institutional Cards
      var cards = Array.from(document.querySelectorAll('.institutional-card')).map(function(card) {
        return {
          href: card.getAttribute('href'),
          title: card.querySelector('.institutional-card-title')?.textContent.trim(),
          desc: card.querySelector('.institutional-card-desc')?.textContent.trim(),
          cta: card.querySelector('.institutional-card-cta span')?.textContent.trim()
        };
      });

      // Computed styles
      var firstCard = document.querySelector('.institutional-card');
      var cardStyle = firstCard ? window.getComputedStyle(firstCard) : null;
      var titleStyle = firstCard ? window.getComputedStyle(firstCard.querySelector('.institutional-card-title')) : null;

      return {
        title: title,
        metaDesc: metaDesc,
        ogTitle: ogTitle,
        breadcrumb: breadcrumb,
        heroBadge: heroBadge,
        heroH1: heroH1,
        dropdownLabel: dropdownLabel,
        dropdownLinks: dropdownLinks,
        megaAboutTab: megaAboutTab,
        megaAboutPanelTitle: megaAboutPanelTitle,
        mobAccTitle: mobAccTitle,
        cardsCount: cards.length,
        cards: cards,
        cardBg: cardStyle?.backgroundColor,
        cardBorder: cardStyle?.borderColor,
        titleColor: titleStyle?.color
      };
    })();
"@

    $enData = Evaluate-Script -ws $ws -expression $enAuditCode
    $qaResults.EnglishHub.DesktopLight = $enData

    Write-Output ("English Title: " + $enData.title)
    Write-Output ("English Hero H1: " + $enData.heroH1)
    Write-Output ("English Dropdown Label: " + $enData.dropdownLabel)
    Write-Output ("English Dropdown Links Count: " + $enData.dropdownLinks.Count)
    Write-Output ("English Institutional Cards Count: " + $enData.cardsCount)

    # Capture English Desktop Light
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_en_hub_desktop_light.png")

    # Switch to Night Mode
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 400

    $enDarkAuditCode = @"
    (function() {
      var firstCard = document.querySelector('.institutional-card');
      var cardStyle = firstCard ? window.getComputedStyle(firstCard) : null;
      var titleStyle = firstCard ? window.getComputedStyle(firstCard.querySelector('.institutional-card-title')) : null;
      var descStyle = firstCard ? window.getComputedStyle(firstCard.querySelector('.institutional-card-desc')) : null;
      var ctaStyle = firstCard ? window.getComputedStyle(firstCard.querySelector('.institutional-card-cta')) : null;
      return {
        cardBg: cardStyle?.backgroundColor,
        cardBorder: cardStyle?.borderColor,
        titleColor: titleStyle?.color,
        descColor: descStyle?.color,
        ctaColor: ctaStyle?.color
      };
    })();
"@
    $enDarkData = Evaluate-Script -ws $ws -expression $enDarkAuditCode
    $qaResults.EnglishHub.DesktopNight = $enDarkData
    Write-Output ("English Dark Card Bg: " + $enDarkData.cardBg + " | Title Color: " + $enDarkData.titleColor)

    # Capture English Desktop Night
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_en_hub_desktop_night.png")

    # Mobile 390x844 Light & Night
    Set-Viewport -ws $ws -width 390 -height 844 -deviceScaleFactor 2.0 -isMobile $true
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'light');" | Out-Null
    Start-Sleep -Milliseconds 400

    $enMobileOverflow = Evaluate-Script -ws $ws -expression "document.documentElement.scrollWidth <= document.documentElement.clientWidth"
    $qaResults.EnglishHub.MobileLightOverflowCheck = $enMobileOverflow
    Write-Output ("English Mobile Overflow Pass: " + $enMobileOverflow)

    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_en_hub_mobile_light.png")

    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_en_hub_mobile_night.png")


    # ==========================================================
    # 2. TEST ARABIC ABOUT US HUB (/ar/about/)
    # ==========================================================
    Write-Output "`n--- TESTING ARABIC ABOUT US HUB ---"
    Navigate-To -ws $ws -url "http://localhost:$HttpPort/ar/about/"

    # Desktop 1280x800
    Set-Viewport -ws $ws -width 1280 -height 800 -deviceScaleFactor 1.0 -isMobile $false
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'light');" | Out-Null
    Start-Sleep -Milliseconds 400

    # Evaluate Arabic Hub Elements
    $arAuditCode = @"
    (function() {
      var title = document.title;
      var lang = document.documentElement.getAttribute('lang');
      var dir = document.documentElement.getAttribute('dir');
      var metaDesc = document.querySelector('meta[name="description"]')?.getAttribute('content');
      var breadcrumb = document.querySelector('.breadcrumbs-wrap')?.textContent.trim().replace(/\s+/g, ' ');
      var heroBadge = document.querySelector('.badge-pill')?.textContent.trim();
      var heroH1 = document.querySelector('.page-hero h1')?.textContent.trim();
      
      // Header dropdown
      var dropdownBtn = document.querySelector('#aboutUsDropdown .nav-dropdown-btn');
      var dropdownLabel = dropdownBtn?.querySelector('span')?.textContent.trim();
      var dropdownLinks = Array.from(document.querySelectorAll('#aboutUsDropdown .category-dropdown-link')).map(function(a) {
        return {
          href: a.getAttribute('href'),
          text: a.querySelector('.category-dropdown-text')?.textContent.trim(),
          isActive: a.classList.contains('active')
        };
      });

      // Mega Menu about tab
      var megaAboutTab = document.querySelector('.mega-cat-tab[data-cat="about"] .mega-cat-tab-title')?.textContent.trim();
      var megaAboutPanelTitle = document.querySelector('#panel-about .mega-panel-title')?.textContent.trim();
      var megaAboutHubBtn = document.querySelector('#panel-about .mega-panel-hub-btn')?.textContent.trim();

      // Mobile Accordion item title
      var mobAccTitle = document.querySelector('.mobile-accordion-item[data-cat="about"] .mobile-acc-title')?.textContent.trim();

      // 4 Institutional Cards
      var cards = Array.from(document.querySelectorAll('.institutional-card')).map(function(card) {
        return {
          href: card.getAttribute('href'),
          title: card.querySelector('.institutional-card-title')?.textContent.trim(),
          desc: card.querySelector('.institutional-card-desc')?.textContent.trim(),
          cta: card.querySelector('.institutional-card-cta span')?.textContent.trim()
        };
      });

      // Computed styles
      var firstCard = document.querySelector('.institutional-card');
      var cardStyle = firstCard ? window.getComputedStyle(firstCard) : null;
      var titleStyle = firstCard ? window.getComputedStyle(firstCard.querySelector('.institutional-card-title')) : null;

      return {
        title: title,
        lang: lang,
        dir: dir,
        metaDesc: metaDesc,
        breadcrumb: breadcrumb,
        heroBadge: heroBadge,
        heroH1: heroH1,
        dropdownLabel: dropdownLabel,
        dropdownLinks: dropdownLinks,
        megaAboutTab: megaAboutTab,
        megaAboutPanelTitle: megaAboutPanelTitle,
        megaAboutHubBtn: megaAboutHubBtn,
        mobAccTitle: mobAccTitle,
        cardsCount: cards.length,
        cards: cards,
        cardBg: cardStyle?.backgroundColor,
        cardBorder: cardStyle?.borderColor,
        titleColor: titleStyle?.color
      };
    })();
"@

    $arData = Evaluate-Script -ws $ws -expression $arAuditCode
    $qaResults.ArabicHub.DesktopLight = $arData

    Write-Output ("Arabic Title: " + $arData.title)
    Write-Output ("Arabic Hero H1: " + $arData.heroH1)
    Write-Output ("Arabic Dropdown Label: " + $arData.dropdownLabel)
    Write-Output ("Arabic Dropdown Links Count: " + $arData.dropdownLinks.Count)
    Write-Output ("Arabic Institutional Cards Count: " + $arData.cardsCount)

    # Capture Arabic Desktop Light
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_ar_hub_desktop_light.png")

    # Switch to Night Mode
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 400

    $arDarkData = Evaluate-Script -ws $ws -expression $enDarkAuditCode
    $qaResults.ArabicHub.DesktopNight = $arDarkData
    Write-Output ("Arabic Dark Card Bg: " + $arDarkData.cardBg + " | Title Color: " + $arDarkData.titleColor)

    # Capture Arabic Desktop Night
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_ar_hub_desktop_night.png")

    # Mobile 390x844 Light & Night
    Set-Viewport -ws $ws -width 390 -height 844 -deviceScaleFactor 2.0 -isMobile $true
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'light');" | Out-Null
    Start-Sleep -Milliseconds 400

    $arMobileOverflow = Evaluate-Script -ws $ws -expression "document.documentElement.scrollWidth <= document.documentElement.clientWidth"
    $qaResults.ArabicHub.MobileLightOverflowCheck = $arMobileOverflow
    Write-Output ("Arabic Mobile Overflow Pass: " + $arMobileOverflow)

    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_ar_hub_mobile_light.png")

    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_ar_hub_mobile_night.png")

    # ==========================================================
    # 3. DESTINATION LINKS INTEGRITY CHECK
    # ==========================================================
    Write-Output "`n--- CHECKING SIBLING DESTINATION URLS ---"
    $linksToCheck = @(
        "/about/", "/contact/", "/disclaimer/", "/privacy-policy/", "/terms/",
        "/ar/about/", "/ar/contact/", "/ar/disclaimer/", "/ar/privacy-policy/", "/ar/terms/"
    )

    foreach ($link in $linksToCheck) {
        $fullUrl = "http://localhost:$HttpPort$link"
        try {
            $resp = Invoke-WebRequest -Uri $fullUrl -UseBasicParsing -TimeoutSec 5
            $status = $resp.StatusCode
        } catch {
            $status = $_.Exception.Response.StatusCode.value__
        }
        $qaResults.LinksIntegrity[$link] = $status
        Write-Output ("$link -> HTTP $status")
        if ($status -ne 200) {
            throw "Link $link returned HTTP $status instead of 200!"
        }
    }

    $qaResults.Status = "PASS"
    $qaResultsJson = $qaResults | ConvertTo-Json -Depth 10
    [System.IO.File]::WriteAllText((Join-Path $ArtifactsDir "qa_bilingual_hub_summary.json"), $qaResultsJson, [System.Text.Encoding]::UTF8)
    Write-Output "`n=== ALL LOCAL QA CHECKS PASSED SUCCESSFULLY ==="

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        try {
            $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait(2000)
        } catch {}
    }
    if ($chromeProcess) {
        Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue
    }
    if ($serverProcess) {
        Stop-Process -Id $serverProcess.Id -Force -ErrorAction SilentlyContinue
    }
    if (Test-Path $tempProfile) {
        Remove-Item -Recurse -Force $tempProfile -ErrorAction SilentlyContinue
    }
}
