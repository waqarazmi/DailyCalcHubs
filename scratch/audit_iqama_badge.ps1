param(
    [int]$CdpPort = 9882,
    [string]$ArtifactsDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
)

$ErrorActionPreference = "Stop"

# 1. Kill any existing instances on port
try {
    Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force
} catch {}

# 2. Launch Chrome pointing to live URL
$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) {
    $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"
}
$tempProfile = Join-Path $env:TEMP ("chrome_badge_audit_" + [System.Guid]::NewGuid().ToString("N"))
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

function Capture-Screenshot {
    param(
        [System.Net.WebSockets.ClientWebSocket]$ws,
        [string]$outputPath,
        [hashtable]$clip = $null
    )
    $params = @{ format = "png" }
    if ($clip) { $params.clip = $clip }
    $res = Send-CdpCommand -ws $ws -method "Page.captureScreenshot" -params $params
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

    Send-CdpCommand -ws $ws -method "Page.enable" | Out-Null
    Send-CdpCommand -ws $ws -method "Runtime.enable" | Out-Null
    Send-CdpCommand -ws $ws -method "DOM.enable" | Out-Null
    Send-CdpCommand -ws $ws -method "CSS.enable" | Out-Null

    # Set viewport to desktop 1280x800
    Send-CdpCommand -ws $ws -method "Emulation.setDeviceMetricsOverride" -params @{
        width = 1280
        height = 800
        deviceScaleFactor = 1.0
        mobile = $false
    } | Out-Null

    # Navigate to live Arabic Iqama Calculator
    $liveUrl = "https://dailycalchubs.com/ar/saudi-iqama-calculator/?t=" + [System.Guid]::NewGuid().ToString("N")
    Send-CdpCommand -ws $ws -method "Page.navigate" -params @{ url = $liveUrl } | Out-Null
    Start-Sleep -Seconds 3

    # Wait until page loaded
    for ($i = 0; $i -lt 10; $i++) {
        $ready = Evaluate-Script -ws $ws -expression "document.readyState"
        if ($ready -eq "complete") { break }
        Start-Sleep -Milliseconds 500
    }

    $auditJs = @"
(() => {
    // Locate the badge by text
    const allSpans = Array.from(document.querySelectorAll('span, div'));
    const targetSpan = allSpans.find(el => el.textContent.includes('محدث لمعايير رسوم 2026') && el.children.length === 0);
    const badge = targetSpan ? targetSpan.closest('.calc-status-badge') || targetSpan.parentElement : document.querySelector('.calc-status-badge');
    
    if (!badge) return { found: false };

    const parent = badge.parentElement;
    const card = badge.closest('.calc-card') || badge.closest('section') || parent;
    const icon = badge.querySelector('i, svg');

    const badgeStyle = window.getComputedStyle(badge);
    const parentStyle = window.getComputedStyle(parent);
    const cardStyle = window.getComputedStyle(card);
    const iconStyle = icon ? window.getComputedStyle(icon) : null;
    const spanStyle = targetSpan ? window.getComputedStyle(targetSpan) : null;

    const badgeRect = badge.getBoundingClientRect();
    const cardRect = card.getBoundingClientRect();

    return {
        found: true,
        badgeTag: badge.tagName.toLowerCase(),
        badgeClass: badge.className,
        badgeId: badge.id || null,
        badgeText: badge.innerText.trim(),
        parentTag: parent.tagName.toLowerCase(),
        parentClass: parent.className,
        cardTag: card.tagName.toLowerCase(),
        cardClass: card.className,
        iconTag: icon ? icon.tagName.toLowerCase() : null,
        iconClass: icon ? icon.className : null,
        
        badgeComputed: {
            backgroundColor: badgeStyle.backgroundColor,
            color: badgeStyle.color,
            borderColor: badgeStyle.borderColor,
            borderWidth: badgeStyle.borderWidth,
            borderStyle: badgeStyle.borderStyle,
            borderRadius: badgeStyle.borderRadius,
            padding: badgeStyle.padding,
            fontSize: badgeStyle.fontSize,
            fontWeight: badgeStyle.fontWeight,
            display: badgeStyle.display,
            alignItems: badgeStyle.alignItems,
            gap: badgeStyle.gap
        },
        cardComputed: {
            backgroundColor: cardStyle.backgroundColor,
            borderColor: cardStyle.borderColor,
            color: cardStyle.color
        },
        iconComputed: iconStyle ? {
            color: iconStyle.color,
            fontSize: iconStyle.fontSize
        } : null,
        spanComputed: spanStyle ? {
            color: spanStyle.color,
            fontSize: spanStyle.fontSize,
            fontWeight: spanStyle.fontWeight
        } : null,
        badgeRect: {
            x: badgeRect.x,
            y: badgeRect.y,
            width: badgeRect.width,
            height: badgeRect.height
        },
        cardHeaderRect: {
            x: cardRect.x,
            y: cardRect.y,
            width: cardRect.width,
            height: 120
        }
    };
})()
"@

    # --- 1. LIGHT MODE AUDIT ---
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'light'); localStorage.setItem('dch_theme', 'light');" | Out-Null
    Start-Sleep -Milliseconds 500

    $lightData = Evaluate-Script -ws $ws -expression $auditJs
    Write-Output "=== LIGHT MODE AUDIT RESULTS ==="
    $lightData | ConvertTo-Json -Depth 5 | Write-Output

    # Capture Light Mode card header screenshot
    if ($lightData.found) {
        $clipLight = @{
            x = [double]$lightData.cardHeaderRect.x
            y = [double]$lightData.cardHeaderRect.y
            width = [double]$lightData.cardHeaderRect.width
            height = 160.0
            scale = 1.0
        }
        Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "audit_iqama_badge_light.png") -clip $clipLight
    }

    # --- 2. NIGHT MODE AUDIT ---
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'dark'); localStorage.setItem('dch_theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 500

    $nightData = Evaluate-Script -ws $ws -expression $auditJs
    Write-Output "`n=== NIGHT MODE AUDIT RESULTS ==="
    $nightData | ConvertTo-Json -Depth 5 | Write-Output

    # Capture Night Mode card header screenshot
    if ($nightData.found) {
        $clipNight = @{
            x = [double]$nightData.cardHeaderRect.x
            y = [double]$nightData.cardHeaderRect.y
            width = [double]$nightData.cardHeaderRect.width
            height = 160.0
            scale = 1.0
        }
        Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "audit_iqama_badge_dark.png") -clip $clipNight
    }

    # Save full json artifact
    $auditSummary = @{
        Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:sszzz")
        AuthorizedUrl = "https://dailycalchubs.com/ar/saudi-iqama-calculator/"
        LightMode = $lightData
        NightMode = $nightData
    }
    $summaryPath = Join-Path $ArtifactsDir "audit_iqama_badge_summary.json"
    $auditSummary | ConvertTo-Json -Depth 6 | Set-Content -Path $summaryPath -Encoding UTF8
    Write-Output "`nSaved audit summary to $summaryPath"

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
