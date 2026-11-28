param(
    [int]$CdpPort = 9869,
    [string]$ArtifactsDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
)

$ErrorActionPreference = "Stop"

Write-Output "=== STARTING LIVE PRODUCTION VERIFICATION FOR ABOUT US FINAL NAVIGATION CORRECTIONS ==="

# 1. Kill any existing Chrome on this port
try {
    Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force
} catch {}

# 2. Launch Chrome
$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) {
    $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"
}
$tempProfile = Join-Path $env:TEMP ("chrome_live_nav_final_" + [System.Guid]::NewGuid().ToString("N"))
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
    Start-Sleep -Seconds 3
}

try {
    $targetsJson = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json"
    $pageTarget = $targetsJson | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    if (-not $pageTarget) {
        throw "Could not find page target in Chrome CDP!"
    }

    $wsUri = [System.Uri]::new($pageTarget.webSocketDebuggerUrl)
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync($wsUri, [System.Threading.CancellationToken]::None).Wait()
    Write-Output "Connected to Chrome CDP target on live production."

    Send-CdpCommand -ws $ws -method "Page.enable" | Out-Null
    Send-CdpCommand -ws $ws -method "Runtime.enable" | Out-Null
    Send-CdpCommand -ws $ws -method "DOM.enable" | Out-Null
    Send-CdpCommand -ws $ws -method "CSS.enable" | Out-Null

    $liveResults = @{
        CommitSha = "65a96a0e8b5689d6eb42e26e2bbb8c8728e20350"
        Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:sszzz")
        PagesAudit = @{}
        SequentialNavEN = @{}
        SequentialNavAR = @{}
        LinksIntegrity = @{}
        Status = "PENDING"
    }

    $allAssertionsPassed = $true

    $pageAuditScript = @"
    (function() {
      var dropdown = document.getElementById('aboutUsDropdown');
      var hubLink = dropdown ? dropdown.querySelector('.about-hub-link') : null;
      var arrowBtn = dropdown ? dropdown.querySelector('.about-arrow-btn') : null;
      var menu = dropdown ? dropdown.querySelector('.category-dropdown-menu') : null;
      var menuLinks = menu ? Array.from(menu.querySelectorAll('.category-dropdown-link')).map(function(a) {
        var textSpan = a.querySelector('.category-dropdown-text');
        return {
          text: (textSpan ? textSpan.textContent : a.textContent).trim(),
          href: a.getAttribute('href'),
          isActive: a.classList.contains('active'),
          ariaCurrent: a.getAttribute('aria-current')
        };
      }) : [];

      var hubStyle = hubLink ? window.getComputedStyle(hubLink) : null;
      var afterStyle = hubLink ? window.getComputedStyle(hubLink, '::after') : null;

      return {
        hasDropdown: !!dropdown,
        hubLinkText: hubLink ? hubLink.textContent.trim() : null,
        hubLinkHref: hubLink ? hubLink.getAttribute('href') : null,
        hubLinkIsActive: hubLink ? hubLink.classList.contains('active') : false,
        hubLinkAriaCurrent: hubLink ? hubLink.getAttribute('aria-current') : null,
        hasArrowBtn: !!arrowBtn,
        arrowAriaExpanded: arrowBtn ? arrowBtn.getAttribute('aria-expanded') : null,
        dropdownLinksCount: menuLinks.length,
        dropdownLinks: menuLinks,
        underlineHeight: afterStyle ? afterStyle.height : null,
        underlineBg: afterStyle ? afterStyle.backgroundColor : null,
        underlineContent: afterStyle ? afterStyle.content : null,
        hubTextColor: hubStyle ? hubStyle.color : null
      };
    })()
"@

    # 1. TEST ALL 10 LIVE INSTITUTIONAL PAGES
    $livePagesToTest = @(
        @{ Url = "https://dailycalchubs.com/about/"; Lang = "en"; Name = "LIVE EN About Hub"; ExpectedParent = "About Us"; ExpectedFirstLink = "Contact & Support" },
        @{ Url = "https://dailycalchubs.com/contact/"; Lang = "en"; Name = "LIVE EN Contact"; ExpectedParent = "About Us"; ExpectedFirstLink = "Contact & Support" },
        @{ Url = "https://dailycalchubs.com/disclaimer/"; Lang = "en"; Name = "LIVE EN Disclaimer"; ExpectedParent = "About Us"; ExpectedFirstLink = "Contact & Support" },
        @{ Url = "https://dailycalchubs.com/privacy-policy/"; Lang = "en"; Name = "LIVE EN Privacy Policy"; ExpectedParent = "About Us"; ExpectedFirstLink = "Contact & Support" },
        @{ Url = "https://dailycalchubs.com/terms/"; Lang = "en"; Name = "LIVE EN Terms"; ExpectedParent = "About Us"; ExpectedFirstLink = "Contact & Support" },
        @{ Url = "https://dailycalchubs.com/ar/about/"; Lang = "ar"; Name = "LIVE AR About Hub"; ExpectedParent = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646\u0020\u0646\u062d\u0646"); ExpectedFirstLink = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u062a\u0648\u0627\u0635\u0644\u0020\u0648\u0627\u0644\u062f\u0639\u0645") },
        @{ Url = "https://dailycalchubs.com/ar/contact/"; Lang = "ar"; Name = "LIVE AR Contact"; ExpectedParent = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646\u0020\u0646\u062d\u0646"); ExpectedFirstLink = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u062a\u0648\u0627\u0635\u0644\u0020\u0648\u0627\u0644\u062f\u0639\u0645") },
        @{ Url = "https://dailycalchubs.com/ar/disclaimer/"; Lang = "ar"; Name = "LIVE AR Disclaimer"; ExpectedParent = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646\u0020\u0646\u062d\u0646"); ExpectedFirstLink = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u062a\u0648\u0627\u0635\u0644\u0020\u0648\u0627\u0644\u062f\u0639\u0645") },
        @{ Url = "https://dailycalchubs.com/ar/privacy-policy/"; Lang = "ar"; Name = "LIVE AR Privacy Policy"; ExpectedParent = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646\u0020\u0646\u062d\u0646"); ExpectedFirstLink = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u062a\u0648\u0627\u0635\u0644\u0020\u0648\u0627\u0644\u062f\u0639\u0645") },
        @{ Url = "https://dailycalchubs.com/ar/terms/"; Lang = "ar"; Name = "LIVE AR Terms"; ExpectedParent = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646\u0020\u0646\u062d\u0646"); ExpectedFirstLink = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u062a\u0648\u0627\u0635\u0644\u0020\u0648\u0627\u0644\u062f\u0639\u0645") }
    )

    Set-Viewport -ws $ws -width 1280 -height 800 -deviceScaleFactor 1.0 -isMobile $false

    Write-Output "`n--- 1. AUDITING ALL 10 LIVE PAGES FOR ACTIVE UNDERLINE & LABELS ---"
    foreach ($p in $livePagesToTest) {
        Navigate-To -ws $ws -url $p.Url
        $audit = Evaluate-Script -ws $ws -expression $pageAuditScript
        $liveResults.PagesAudit[$p.Url] = $audit

        $isUnderlineOk = ($audit.underlineHeight -eq "3px")
        $isParentOk = ($audit.hubLinkText -eq $p.ExpectedParent)
        $isParentActive = ($audit.hubLinkIsActive -eq $true)
        $isCountOk = ($audit.dropdownLinksCount -eq 4)
        $firstLink = if ($audit.dropdownLinks.Count -gt 0) { $audit.dropdownLinks[0].text } else { "" }
        $isFirstLinkOk = ($firstLink -eq $p.ExpectedFirstLink)

        Write-Output ("Live Page: {0}" -f $p.Name)
        Write-Output ("  Parent Link Text: '{0}' (OK: {1})" -f $audit.hubLinkText, $isParentOk)
        Write-Output ("  Parent Active: {0} (OK: {1})" -f $audit.hubLinkIsActive, $isParentActive)
        Write-Output ("  Underline Height: {0}, Content: {1}, Bg: {2} (OK: {3})" -f $audit.underlineHeight, $audit.underlineContent, $audit.underlineBg, $isUnderlineOk)
        Write-Output ("  Dropdown Count: {0} (OK: {1})" -f $audit.dropdownLinksCount, $isCountOk)
        Write-Output ("  First Link Text: '{0}' (OK: {1})" -f $firstLink, $isFirstLinkOk)

        if (-not ($isParentOk -and $isParentActive -and $isUnderlineOk -and $isCountOk -and $isFirstLinkOk)) {
            $allAssertionsPassed = $false
            Write-Output ("  >>> FAILED LIVE ASSERTION ON: {0} <<<" -f $p.Name)
        }
    }

    # 2. LIVE SEQUENTIAL NAVIGATION IN ENGLISH
    Write-Output "`n--- 2. LIVE SEQUENTIAL NAVIGATION (ENGLISH) ---"
    $enLiveSequence = @(
        "https://dailycalchubs.com/about/",
        "https://dailycalchubs.com/contact/",
        "https://dailycalchubs.com/disclaimer/",
        "https://dailycalchubs.com/privacy-policy/",
        "https://dailycalchubs.com/terms/",
        "https://dailycalchubs.com/about/"
    )
    for ($s = 0; $s -lt $enLiveSequence.Length; $s++) {
        $seqUrl = $enLiveSequence[$s]
        Navigate-To -ws $ws -url $seqUrl
        $audit = Evaluate-Script -ws $ws -expression $pageAuditScript
        $liveResults.SequentialNavEN["Step_$s"] = @{ Url = $seqUrl; HubActive = $audit.hubLinkIsActive; UnderlineHeight = $audit.underlineHeight }
        Write-Output ("Live Step {0}: {1} -> Hub Active: {2}, Underline Height: {3}" -f $s, $seqUrl, $audit.hubLinkIsActive, $audit.underlineHeight)
        if (-not ($audit.hubLinkIsActive -and $audit.underlineHeight -eq "3px")) {
            $allAssertionsPassed = $false
            Write-Output ">>> FAILED ASSERTION IN LIVE EN SEQUENTIAL STEP $s <<<"
        }
    }

    # 3. LIVE SEQUENTIAL NAVIGATION IN ARABIC
    Write-Output "`n--- 3. LIVE SEQUENTIAL NAVIGATION (ARABIC) ---"
    $arLiveSequence = @(
        "https://dailycalchubs.com/ar/about/",
        "https://dailycalchubs.com/ar/contact/",
        "https://dailycalchubs.com/ar/disclaimer/",
        "https://dailycalchubs.com/ar/privacy-policy/",
        "https://dailycalchubs.com/ar/terms/",
        "https://dailycalchubs.com/ar/about/"
    )
    for ($s = 0; $s -lt $arLiveSequence.Length; $s++) {
        $seqUrl = $arLiveSequence[$s]
        Navigate-To -ws $ws -url $seqUrl
        $audit = Evaluate-Script -ws $ws -expression $pageAuditScript
        $liveResults.SequentialNavAR["Step_$s"] = @{ Url = $seqUrl; HubActive = $audit.hubLinkIsActive; UnderlineHeight = $audit.underlineHeight }
        Write-Output ("Live Step {0}: {1} -> Hub Active: {2}, Underline Height: {3}" -f $s, $seqUrl, $audit.hubLinkIsActive, $audit.underlineHeight)
        if (-not ($audit.hubLinkIsActive -and $audit.underlineHeight -eq "3px")) {
            $allAssertionsPassed = $false
            Write-Output ">>> FAILED ASSERTION IN LIVE AR SEQUENTIAL STEP $s <<<"
        }
    }

    # 4. CAPTURE LIVE EVIDENCE SCREENSHOTS
    Write-Output "`n--- 4. CAPTURING LIVE EVIDENCE SCREENSHOTS ---"
    # EN Desktop Light
    Navigate-To -ws $ws -url "https://dailycalchubs.com/about/"
    Set-Viewport -ws $ws -width 1280 -height 800 -deviceScaleFactor 1.0 -isMobile $false
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'light')" | Out-Null
    Evaluate-Script -ws $ws -expression "var btn = document.querySelector('#aboutUsDropdown .about-arrow-btn'); if (btn) btn.click();" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_en_nav_desktop_light.png")

    # EN Desktop Night
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'dark')" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_en_nav_desktop_night.png")

    # EN Mobile Light
    Set-Viewport -ws $ws -width 390 -height 844 -deviceScaleFactor 2.0 -isMobile $true
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'light')" | Out-Null
    Evaluate-Script -ws $ws -expression "var mBtn = document.getElementById('mobileMenuBtn'); if (mBtn) mBtn.click();" | Out-Null
    Start-Sleep -Milliseconds 500
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_en_nav_mobile_light.png")

    # EN Mobile Night
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'dark')" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_en_nav_mobile_night.png")

    # AR Desktop Light
    Navigate-To -ws $ws -url "https://dailycalchubs.com/ar/about/"
    Set-Viewport -ws $ws -width 1280 -height 800 -deviceScaleFactor 1.0 -isMobile $false
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'light')" | Out-Null
    Evaluate-Script -ws $ws -expression "var btn = document.querySelector('#aboutUsDropdown .about-arrow-btn'); if (btn) btn.click();" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_ar_nav_desktop_light.png")

    # AR Desktop Night
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'dark')" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_ar_nav_desktop_night.png")

    # AR Mobile Light
    Set-Viewport -ws $ws -width 390 -height 844 -deviceScaleFactor 2.0 -isMobile $true
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'light')" | Out-Null
    Evaluate-Script -ws $ws -expression "var mBtn = document.getElementById('mobileMenuBtn'); if (mBtn) mBtn.click();" | Out-Null
    Start-Sleep -Milliseconds 500
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_ar_nav_mobile_light.png")

    # AR Mobile Night
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'dark')" | Out-Null
    Start-Sleep -Milliseconds 400
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "live_prod_ar_nav_mobile_night.png")

    # 5. VERIFY ALL 10 INSTITUTIONAL URLS HTTP 200 ON LIVE EDGE
    Write-Output "`n--- 5. VERIFYING 10 LIVE INSTITUTIONAL URLS HTTP 200 ---"
    $liveInstitutionalUrls = @(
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

    foreach ($u in $liveInstitutionalUrls) {
        try {
            $resp = Invoke-WebRequest -Uri $u -UseBasicParsing -TimeoutSec 10
            $status = $resp.StatusCode
            Write-Output ("Live URL: {0} -> HTTP {1}" -f $u, $status)
            $liveResults.LinksIntegrity[$u] = $status
            if ($status -ne 200) { $allAssertionsPassed = $false }
        } catch {
            Write-Output ("Live URL: {0} -> FAILED: {1}" -f $u, $_.Exception.Message)
            $liveResults.LinksIntegrity[$u] = "ERROR"
            $allAssertionsPassed = $false
        }
    }

    if ($allAssertionsPassed) {
        $liveResults.Status = "PASS"
        Write-Output "LIVE PRODUCTION QA: PASS - ALL 10 PAGES CONFIRMED"
    } else {
        $liveResults.Status = "FAIL"
        Write-Output "LIVE PRODUCTION QA: FAIL - ONE OR MORE ASSERTIONS FAILED"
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
