param(
    [int]$HttpPort = 8089,
    [int]$CdpPort = 9875,
    [string]$ArtifactsDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
)

$ErrorActionPreference = "Stop"

Write-Output "=== STARTING COMPREHENSIVE LOCAL QA FOR 16 BREADCRUMB CORRECTIONS ==="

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
$tempProfile = Join-Path $env:TEMP ("chrome_qa_bc_" + [System.Guid]::NewGuid().ToString("N"))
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
    "http://localhost:$HttpPort/about/"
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
    Start-Sleep -Milliseconds 300
}

function Navigate-To {
    param(
        [System.Net.WebSockets.ClientWebSocket]$ws,
        [string]$url
    )
    Send-CdpCommand -ws $ws -method "Page.navigate" -params @{ url = $url } | Out-Null
    Start-Sleep -Milliseconds 800
}

try {
    $targetsJson = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json"
    $pageTarget = $targetsJson | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    if (-not $pageTarget) { throw "Could not find page target in Chrome CDP!" }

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
        HubsAudit = @{}
        InstitutionalAudit = @{}
        RegressionAudit = @{}
    }

    $inspectJs = @"
(() => {
    const bar = document.querySelector('.breadcrumbs-bar, .breadcrumbs-wrap, .breadcrumb-bar');
    if (!bar) return { exists: false };
    const wrap = bar.classList.contains('breadcrumbs-wrap') ? bar : (bar.querySelector('.container, .breadcrumb-container') || bar);
    const links = Array.from(bar.querySelectorAll('a')).map(a => ({ text: a.innerText.trim(), href: a.getAttribute('href') }));
    const current = bar.querySelector('.current-crumb, span:last-child');
    const currentText = current ? current.innerText.trim() : '';
    const style = window.getComputedStyle(bar);
    return {
        exists: true,
        itemCount: links.length + (currentText ? 1 : 0),
        links: links,
        currentText: currentText,
        position: style.position,
        top: style.top,
        zIndex: style.zIndex,
        padding: style.padding,
        fontSize: style.fontSize,
        borderBottom: style.borderBottom,
        backgroundColor: style.backgroundColor,
        color: style.color
    };
})()
"@

    # A. Audit 8 Category Hubs
    $hubs = @(
        @{ Url = "http://localhost:$HttpPort/saudi-iqama-calculator/"; Name = "saudi-iqama"; Lang = "en"; ExpectedItems = 2; ExpCurrent = "Saudi Iqama Calculator"; ExpHome = "/" },
        @{ Url = "http://localhost:$HttpPort/everyday-smart-calculator/"; Name = "everyday-smart"; Lang = "en"; ExpectedItems = 2; ExpCurrent = "Everyday Smart Calculator"; ExpHome = "/" },
        @{ Url = "http://localhost:$HttpPort/shariah-sip-calculator/"; Name = "shariah-sip"; Lang = "en"; ExpectedItems = 2; ExpCurrent = "Shariah SIP Calculator"; ExpHome = "/" },
        @{ Url = "http://localhost:$HttpPort/travel-booking-calculator/"; Name = "travel-booking"; Lang = "en"; ExpectedItems = 2; ExpCurrent = "Travel & Booking Calculator"; ExpHome = "/" },
        @{ Url = "http://localhost:$HttpPort/ar/saudi-iqama-calculator/"; Name = "ar-saudi-iqama"; Lang = "ar"; ExpectedItems = 2; ExpCurrent = [System.Text.RegularExpressions.Regex]::Unescape("\u062d\u0627\u0633\u0628\u0629\u0020\u0631\u0633\u0648\u0645\u0020\u0627\u0644\u0625\u0642\u0627\u0645\u0629\u0020\u0648\u0627\u0644\u0645\u0631\u0627\u0641\u0642\u064a\u0646"); ExpHome = "/ar/" },
        @{ Url = "http://localhost:$HttpPort/ar/everyday-smart-calculator/"; Name = "ar-everyday-smart"; Lang = "ar"; ExpectedItems = 2; ExpCurrent = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u062d\u0627\u0633\u0628\u0629\u0020\u0627\u0644\u064a\u0648\u0645\u064a\u0629\u0020\u0627\u0644\u0630\u0643\u064a\u0629"); ExpHome = "/ar/" },
        @{ Url = "http://localhost:$HttpPort/ar/shariah-sip-calculator/"; Name = "ar-shariah-sip"; Lang = "ar"; ExpectedItems = 2; ExpCurrent = [System.Text.RegularExpressions.Regex]::Unescape("\u062d\u0627\u0633\u0628\u0629\u0020\u0627\u0644\u0627\u0633\u062a\u062b\u0645\u0627\u0631\u0020\u0648\u0627\u0644\u0627\u062f\u062e\u0627\u0631\u0020\u0627\u0644\u0645\u062a\u0648\u0627\u0641\u0642\u0020\u0645\u0639\u0020\u0627\u0644\u0634\u0631\u064a\u0639\u0629"); ExpHome = "/ar/" },
        @{ Url = "http://localhost:$HttpPort/ar/travel-booking-calculator/"; Name = "ar-travel-booking"; Lang = "ar"; ExpectedItems = 2; ExpCurrent = [System.Text.RegularExpressions.Regex]::Unescape("\u062d\u0627\u0633\u0628\u0629\u0020\u0627\u0644\u0633\u0641\u0631\u0020\u0648\u062d\u062c\u0648\u0632\u0627\u062a\u0020\u0627\u0644\u0637\u064a\u0631\u0627\u0646\u0020\u0648\u0627\u0644\u0641\u0646\u0627\u062f\u0642"); ExpHome = "/ar/" }
    )

    Write-Output "`n--- Verifying 8 Category Hubs ---"
    foreach ($h in $hubs) {
        Navigate-To -ws $ws -url $h.Url
        $info = Evaluate-Script -ws $ws -expression $inspectJs
        $passed = ($info.exists -and $info.itemCount -eq $h.ExpectedItems -and $info.links[0].href -eq $h.ExpHome -and $info.currentText -eq $h.ExpCurrent)
        Write-Output ("Hub: " + $h.Name + " -> Exists: " + $info.exists + ", Items: " + $info.itemCount + ", Current: " + $info.currentText + ", HomeHref: " + $info.links[0].href + ", PASS: " + $passed)
        $qaResults.HubsAudit[$h.Name] = @{
            Url = $h.Url
            Info = $info
            Passed = $passed
        }
    }

    # B. Audit 8 Institutional Child Pages
    $instPages = @(
        @{ Url = "http://localhost:$HttpPort/contact/"; Name = "contact"; ExpHome = "/"; ExpHub = "/about/"; ExpCurrent = "Contact & Support" },
        @{ Url = "http://localhost:$HttpPort/disclaimer/"; Name = "disclaimer"; ExpHome = "/"; ExpHub = "/about/"; ExpCurrent = "Legal Disclaimer" },
        @{ Url = "http://localhost:$HttpPort/privacy-policy/"; Name = "privacy-policy"; ExpHome = "/"; ExpHub = "/about/"; ExpCurrent = "Privacy Policy" },
        @{ Url = "http://localhost:$HttpPort/terms/"; Name = "terms"; ExpHome = "/"; ExpHub = "/about/"; ExpCurrent = "Terms of Service" },
        @{ Url = "http://localhost:$HttpPort/ar/contact/"; Name = "ar-contact"; ExpHome = "/ar/"; ExpHub = "/ar/about/"; ExpCurrent = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u062a\u0635\u0644\u0020\u0628\u0646\u0627\u0020\u0648\u0627\u0644\u062f\u0639\u0645\u0020\u0627\u0644\u0641\u0646\u064a") },
        @{ Url = "http://localhost:$HttpPort/ar/disclaimer/"; Name = "ar-disclaimer"; ExpHome = "/ar/"; ExpHub = "/ar/about/"; ExpCurrent = [System.Text.RegularExpressions.Regex]::Unescape("\u0625\u062e\u0644\u0627\u0621\u0020\u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629\u0020\u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629") },
        @{ Url = "http://localhost:$HttpPort/ar/privacy-policy/"; Name = "ar-privacy-policy"; ExpHome = "/ar/"; ExpHub = "/ar/about/"; ExpCurrent = [System.Text.RegularExpressions.Regex]::Unescape("\u0633\u064a\u0627\u0633\u0629\u0020\u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629") },
        @{ Url = "http://localhost:$HttpPort/ar/terms/"; Name = "ar-terms"; ExpHome = "/ar/"; ExpHub = "/ar/about/"; ExpCurrent = [System.Text.RegularExpressions.Regex]::Unescape("\u0634\u0631\u0648\u0637\u0020\u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645") }
    )

    Write-Output "`n--- Verifying 8 Institutional Child Pages ---"
    foreach ($p in $instPages) {
        Navigate-To -ws $ws -url $p.Url
        $info = Evaluate-Script -ws $ws -expression $inspectJs
        $hasHubLink = ($info.links.Length -ge 2 -and $info.links[1].href -eq $p.ExpHub)
        $passed = ($info.exists -and $info.itemCount -eq 3 -and $info.links[0].href -eq $p.ExpHome -and $hasHubLink -and $info.currentText -eq $p.ExpCurrent)
        Write-Output ("Inst: " + $p.Name + " -> Items: " + $info.itemCount + ", HomeHref: " + $info.links[0].href + ", HubHref: " + $info.links[1].href + ", Current: " + $info.currentText + ", PASS: " + $passed)
        $qaResults.InstitutionalAudit[$p.Name] = @{
            Url = $p.Url
            Info = $info
            Passed = $passed
        }
    }

    # C. Desktop & Mobile Viewport + Light & Dark Screenshots
    Write-Output "`n--- Capturing QA Screenshots across Viewports & Themes ---"
    # Desktop Light
    Set-Viewport -ws $ws -width 1280 -height 800
    Navigate-To -ws $ws -url "http://localhost:$HttpPort/saudi-iqama-calculator/"
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_bc_en_iqama_desktop_light.png")

    Navigate-To -ws $ws -url "http://localhost:$HttpPort/contact/"
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_bc_en_contact_desktop_light.png")

    Navigate-To -ws $ws -url "http://localhost:$HttpPort/ar/saudi-iqama-calculator/"
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_bc_ar_iqama_desktop_light.png")

    Navigate-To -ws $ws -url "http://localhost:$HttpPort/ar/contact/"
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_bc_ar_contact_desktop_light.png")

    # Dark Mode
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'dark'); localStorage.setItem('dch_theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 300
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_bc_ar_contact_desktop_dark.png")

    Navigate-To -ws $ws -url "http://localhost:$HttpPort/saudi-iqama-calculator/"
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 300
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_bc_en_iqama_desktop_dark.png")

    # Mobile Viewport
    Set-Viewport -ws $ws -width 390 -height 844 -deviceScaleFactor 2.0 -isMobile $true
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'light'); localStorage.setItem('dch_theme', 'light');" | Out-Null
    Start-Sleep -Milliseconds 300
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_bc_en_iqama_mobile_light.png")

    Navigate-To -ws $ws -url "http://localhost:$HttpPort/ar/contact/"
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_bc_ar_contact_mobile_light.png")

    # Save summary JSON
    $jsonPath = Join-Path $ArtifactsDir "qa_breadcrumb_remediation_summary.json"
    $qaResults | ConvertTo-Json -Depth 5 | Set-Content -Path $jsonPath -Encoding UTF8
    Write-Output "QA summary JSON saved to $jsonPath"

} finally {
    try { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "done", [System.Threading.CancellationToken]::None).Wait() } catch {}
    Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue
    Stop-Process -Id $serverProcess.Id -Force -ErrorAction SilentlyContinue
    Remove-Item $tempProfile -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Output "`n=== QA EXECUTION COMPLETED SUCCESSFULLY ==="
