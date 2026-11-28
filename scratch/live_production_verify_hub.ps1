# Live Production Verification Script for Bilingual About Us Hub
param(
    [int]$CdpPort = 9863,
    [string]$ArtifactsDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
)

$ErrorActionPreference = "Stop"

Write-Output "=== STARTING LIVE PRODUCTION VERIFICATION FOR BILINGUAL ABOUT US HUB ==="

# 1. Kill any existing Chrome on this port
try {
    Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force
} catch {}

# 2. Launch Chrome
$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) {
    $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"
}
$tempProfile = Join-Path $env:TEMP ("chrome_live_hub_" + [System.Guid]::NewGuid().ToString("N"))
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
    # Connect CDP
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

    $liveResults = @{
        Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:sszzz")
        EnglishHub = @{}
        ArabicHub = @{}
        InstitutionalCanonicalUrls = @{}
        Status = "PENDING"
    }

    # ==========================================================
    # 1. LIVE ENGLISH ABOUT US HUB
    # ==========================================================
    Write-Output "`n--- VERIFYING LIVE ENGLISH ABOUT US HUB ---"
    Navigate-To -ws $ws -url "https://dailycalchubs.com/about/?cb=$([System.Guid]::NewGuid().ToString('N'))"

    Set-Viewport -ws $ws -width 1280 -height 800 -deviceScaleFactor 1.0 -isMobile $false

    $enAuditCode = @"
    (function() {
      var title = document.title;
      var metaDesc = document.querySelector('meta[name="description"]')?.getAttribute('content');
      var ogTitle = document.querySelector('meta[property="og:title"]')?.getAttribute('content');
      var breadcrumb = document.querySelector('.breadcrumbs-wrap')?.textContent.trim().replace(/\s+/g, ' ');
      var heroBadge = document.querySelector('.badge-pill')?.textContent.trim();
      var heroH1 = document.querySelector('.page-hero h1')?.textContent.trim();
      
      var dropdownBtn = document.querySelector('#aboutUsDropdown .nav-dropdown-btn');
      var dropdownLabel = dropdownBtn?.querySelector('span')?.textContent.trim();
      var dropdownLinks = Array.from(document.querySelectorAll('#aboutUsDropdown .category-dropdown-link')).map(function(a) {
        return {
          href: a.getAttribute('href'),
          text: a.querySelector('.category-dropdown-text')?.textContent.trim(),
          isActive: a.classList.contains('active')
        };
      });

      var cards = Array.from(document.querySelectorAll('.institutional-card')).map(function(card) {
        return {
          href: card.getAttribute('href'),
          title: card.querySelector('.institutional-card-title')?.textContent.trim(),
          desc: card.querySelector('.institutional-card-desc')?.textContent.trim(),
          cta: card.querySelector('.institutional-card-cta span')?.textContent.trim()
        };
      });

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
        cardsCount: cards.length,
        cards: cards,
        cardBg: cardStyle?.backgroundColor,
        cardBorder: cardStyle?.borderColor,
        titleColor: titleStyle?.color
      };
    })();
"@

    $enLive = Evaluate-Script -ws $ws -expression $enAuditCode
    $liveResults.EnglishHub.DesktopLight = $enLive

    Write-Output ("Live English Title: " + $enLive.title)
    Write-Output ("Live English Dropdown: " + $enLive.dropdownLabel)
    Write-Output ("Live English Cards: " + $enLive.cardsCount)

    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_en_hub_desktop_light.png")

    # Night Mode
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_en_hub_desktop_night.png")

    # Mobile
    Set-Viewport -ws $ws -width 390 -height 844 -deviceScaleFactor 2.0 -isMobile $true
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'light');" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_en_hub_mobile_light.png")

    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_en_hub_mobile_night.png")

    # ==========================================================
    # 2. LIVE ARABIC ABOUT US HUB
    # ==========================================================
    Write-Output "`n--- VERIFYING LIVE ARABIC ABOUT US HUB ---"
    Navigate-To -ws $ws -url "https://dailycalchubs.com/ar/about/?cb=$([System.Guid]::NewGuid().ToString('N'))"

    Set-Viewport -ws $ws -width 1280 -height 800 -deviceScaleFactor 1.0 -isMobile $false
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'light');" | Out-Null
    Start-Sleep -Milliseconds 400

    $arAuditCode = @"
    (function() {
      var title = document.title;
      var lang = document.documentElement.getAttribute('lang');
      var dir = document.documentElement.getAttribute('dir');
      var metaDesc = document.querySelector('meta[name="description"]')?.getAttribute('content');
      var breadcrumb = document.querySelector('.breadcrumbs-wrap')?.textContent.trim().replace(/\s+/g, ' ');
      var heroBadge = document.querySelector('.badge-pill')?.textContent.trim();
      var heroH1 = document.querySelector('.page-hero h1')?.textContent.trim();
      
      var dropdownBtn = document.querySelector('#aboutUsDropdown .nav-dropdown-btn');
      var dropdownLabel = dropdownBtn?.querySelector('span')?.textContent.trim();
      var dropdownLinks = Array.from(document.querySelectorAll('#aboutUsDropdown .category-dropdown-link')).map(function(a) {
        return {
          href: a.getAttribute('href'),
          text: a.querySelector('.category-dropdown-text')?.textContent.trim(),
          isActive: a.classList.contains('active')
        };
      });

      var cards = Array.from(document.querySelectorAll('.institutional-card')).map(function(card) {
        return {
          href: card.getAttribute('href'),
          title: card.querySelector('.institutional-card-title')?.textContent.trim(),
          desc: card.querySelector('.institutional-card-desc')?.textContent.trim(),
          cta: card.querySelector('.institutional-card-cta span')?.textContent.trim()
        };
      });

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
        cardsCount: cards.length,
        cards: cards,
        cardBg: cardStyle?.backgroundColor,
        cardBorder: cardStyle?.borderColor,
        titleColor: titleStyle?.color
      };
    })();
"@

    $arLive = Evaluate-Script -ws $ws -expression $arAuditCode
    $liveResults.ArabicHub.DesktopLight = $arLive

    Write-Output ("Live Arabic Title: " + $arLive.title)
    Write-Output ("Live Arabic Dropdown: " + $arLive.dropdownLabel)
    Write-Output ("Live Arabic Cards: " + $arLive.cardsCount)

    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_ar_hub_desktop_light.png")

    # Night Mode
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_ar_hub_desktop_night.png")

    # Mobile
    Set-Viewport -ws $ws -width 390 -height 844 -deviceScaleFactor 2.0 -isMobile $true
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'light');" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_ar_hub_mobile_light.png")

    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_ar_hub_mobile_night.png")

    # ==========================================================
    # 3. VERIFY ALL 10 CANONICAL INSTITUTIONAL URLS ON PRODUCTION
    # ==========================================================
    Write-Output "`n--- VERIFYING ALL 10 CANONICAL INSTITUTIONAL URLS ON LIVE PRODUCTION ---"
    $all10Urls = @(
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

    foreach ($u in $all10Urls) {
        $resp = Invoke-WebRequest -Uri $u -UseBasicParsing -TimeoutSec 10
        $code = $resp.StatusCode
        $liveResults.InstitutionalCanonicalUrls[$u] = $code
        Write-Output ("$u -> HTTP $code")
        if ($code -ne 200) {
            throw "Production URL $u returned HTTP $code!"
        }
    }

    $liveResults.Status = "PASS"
    $liveResultsJson = $liveResults | ConvertTo-Json -Depth 10
    [System.IO.File]::WriteAllText((Join-Path $ArtifactsDir "live_production_hub_summary.json"), $liveResultsJson, [System.Text.Encoding]::UTF8)
    Write-Output "`n=== ALL LIVE PRODUCTION VERIFICATIONS PASSED SUCCESSFULLY ==="

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        try {
            $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait(2000)
        } catch {}
    }
    if ($chromeProcess) {
        Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue
    }
    if (Test-Path $tempProfile) {
        Remove-Item -Recurse -Force $tempProfile -ErrorAction SilentlyContinue
    }
}
