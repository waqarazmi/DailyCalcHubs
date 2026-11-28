param(
    [int]$port = 15690,
    [int]$cdpPort = 9998
)
$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$cdpPort*" } | Stop-Process -Force } catch {}

# 1. Start Server
$serverProc = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File scratch/server_runner.ps1 -port $port" -PassThru
Start-Sleep -Seconds 2

# 2. Start Chrome
$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_scroll_audit2_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null
$chromeProc = Start-Process $chromePath -ArgumentList @(
    "--remote-debugging-port=$cdpPort",
    "--user-data-dir=$tempProfile",
    "--headless=new",
    "about:blank"
) -PassThru
Start-Sleep -Seconds 2

try {
    $targets = Invoke-RestMethod "http://localhost:$cdpPort/json"
    $page = $targets | Where-Object { $_.type -eq "page" } | Select-Object -First 1

    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync([System.Uri]::new($page.webSocketDebuggerUrl), [System.Threading.CancellationToken]::None).Wait()

    $cmdId = 0
    function Send-Cmd($method, $params = @{}) {
        $script:cmdId++
        $id = $script:cmdId
        $msg = @{ id = $id; method = $method; params = $params } | ConvertTo-Json -Compress -Depth 10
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
            $str = [System.Text.Encoding]::UTF8.GetString($ms.ToArray())
            $json = $str | ConvertFrom-Json
            if ($json.id -eq $id) { return $json }
        }
    }

    function Eval-Js($expr, [bool]$awaitPromise = $false) {
        $evalRes = Send-Cmd "Runtime.evaluate" @{ expression = $expr; returnByValue = $true; awaitPromise = $awaitPromise }
        if ($evalRes.result -and $evalRes.result.result -and ($evalRes.result.result.value -ne $null)) {
            return $evalRes.result.result.value
        } elseif ($evalRes.result -and ($evalRes.result.value -ne $null)) {
            return $evalRes.result.value
        }
        return $null
    }

    Send-Cmd "Page.enable" | Out-Null
    Send-Cmd "Runtime.enable" | Out-Null

    $viewports = @(
        @{ name = "Desktop_1440x900"; w = 1440; h = 900; mob = $false },
        @{ name = "Laptop_1280x800"; w = 1280; h = 800; mob = $false },
        @{ name = "Mobile_390x844"; w = 390; h = 844; mob = $true },
        @{ name = "Mobile_375x667"; w = 375; h = 667; mob = $true },
        @{ name = "Mobile_360x740"; w = 360; h = 740; mob = $true }
    )

    $urls = @(
        @{ lang = "EN"; url = "http://localhost:$port/contact/" },
        @{ lang = "AR"; url = "http://localhost:$port/ar/contact/" }
    )

    $detailedReport = [ordered]@{}

    foreach ($u in $urls) {
        $detailedReport[$u.lang] = [ordered]@{}

        foreach ($vp in $viewports) {
            Write-Output "Auditing $($u.lang) on $($vp.name)..."
            Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = $vp.w; height = $vp.h; deviceScaleFactor = 1; mobile = $vp.mob } | Out-Null
            Send-Cmd "Page.navigate" @{ url = $u.url } | Out-Null
            Start-Sleep -Seconds 2

            # Always clear localStorage on page load so rate limit never triggers!
            Eval-Js "localStorage.clear();" | Out-Null

            $runAudit = @'
new Promise((resolve) => {
  const header = document.querySelector('.site-header');
  const breadcrumbs = document.querySelector('.breadcrumbs-section, .breadcrumbs-bar, .breadcrumb-bar');
  const submitBtn = document.getElementById('submitBtn');
  const headerCs = header ? window.getComputedStyle(header) : null;
  const breadcrumbsCs = breadcrumbs ? window.getComputedStyle(breadcrumbs) : null;

  const headerH = header ? header.offsetHeight : 0;
  const breadcrumbsH = breadcrumbs ? breadcrumbs.offsetHeight : 0;

  // Fill form
  document.getElementById('contactName').value = 'Auditor';
  document.getElementById('contactEmail').value = 'audit@example.com';
  document.getElementById('contactCategory').selectedIndex = 0;
  document.getElementById('contactSubject').value = 'Question on exchange rates';
  document.getElementById('contactMsg').value = 'How frequently are currency exchange rates updated on DailyCalcHubs?';

  // Scroll submit button to center
  submitBtn.scrollIntoView({ block: 'center' });
  const scrollYAtClick = Math.round(window.scrollY);

  // Set up tracking
  window.scrollLog = [];
  const startT = performance.now();
  function record() {
    window.scrollLog.push({
      t: Math.round(performance.now() - startT),
      y: Math.round(window.scrollY)
    });
  }
  window.addEventListener('scroll', record, { passive: true });
  record();

  // Submit form
  const form = document.getElementById('contactForm');
  const event = new Event('submit', { cancelable: true });
  form.dispatchEvent(event);

  setTimeout(() => {
    window.removeEventListener('scroll', record);

    const statusBox = document.getElementById('formStatusMsg');
    const boxRect = statusBox.getBoundingClientRect();
    const hRect = header ? header.getBoundingClientRect() : null;
    const bRect = breadcrumbs ? breadcrumbs.getBoundingClientRect() : null;

    const docH = document.documentElement.scrollHeight;
    const vpW = window.innerWidth;
    const vpH = window.innerHeight;

    const cardH = statusBox.offsetHeight;
    const cardTop = boxRect.top;
    const cardBottom = boxRect.bottom;

    const hBottom = hRect ? hRect.bottom : 0;
    const bBottom = bRect ? bRect.bottom : 0;
    const effectiveStickyH = Math.max(hBottom, bBottom);

    // Compute velocity profiles
    const log = window.scrollLog || [];
    let maxVelocityPxPerSec = 0;
    for (let i = 1; i < log.length; i++) {
      const dt = log[i].t - log[i-1].t;
      const dy = Math.abs(log[i].y - log[i-1].y);
      if (dt > 0) {
        const v = Math.round((dy / dt) * 1000);
        if (v > maxVelocityPxPerSec) maxVelocityPxPerSec = v;
      }
    }

    const first = log.length > 0 ? log[0] : { t: 0, y: scrollYAtClick };
    const last = log.length > 0 ? log[log.length - 1] : { t: 0, y: Math.round(window.scrollY) };
    const totalDuration = last.t - first.t;
    const totalTravel = last.y - first.y;

    // Viewport focal calculations
    // How much space is available below sticky obstacles?
    const availableHeightBelowSticky = vpH - effectiveStickyH;
    // Where is the center of the available space?
    const availableSpaceCenterY = effectiveStickyH + (availableHeightBelowSticky / 2);
    // Where is the center of the card currently?
    const cardCenterY = cardTop + (cardH / 2);
    // Distance between card center and available space center
    const centeringOffset = Math.round(cardCenterY - availableSpaceCenterY);

    // Space below the card to bottom of viewport
    const spaceBelowCard = Math.round(vpH - cardBottom);
    // Clearance above card to sticky obstacle
    const clearanceAboveToSticky = Math.round(cardTop - effectiveStickyH);

    resolve({
      viewport: { width: vpW, height: vpH },
      obstacles: {
        headerHeight: headerH,
        breadcrumbsHeight: breadcrumbsH,
        effectiveStickyBottom: Math.round(effectiveStickyH),
        headerPosition: headerCs ? headerCs.position : '',
        breadcrumbsPosition: breadcrumbsCs ? breadcrumbsCs.position : ''
      },
      kinetics: {
        startScrollY: scrollYAtClick,
        finalScrollY: Math.round(window.scrollY),
        travelDistancePx: totalTravel,
        durationMs: totalDuration,
        sampleCount: log.length,
        maxVelocityPxPerSec: maxVelocityPxPerSec,
        samples: log.slice(0, 15) // First 15 samples
      },
      cardGeometry: {
        cardHeight: cardH,
        rectTop: Math.round(cardTop),
        rectBottom: Math.round(cardBottom),
        clearanceAboveToHeader: Math.round(cardTop - hBottom),
        clearanceAboveToBreadcrumbs: Math.round(cardTop - bBottom),
        clearanceAboveToEffectiveSticky: clearanceAboveToSticky,
        isCoveredByHeader: cardTop < hBottom,
        isCoveredByBreadcrumbs: cardTop < bBottom,
        spaceBelowCard: spaceBelowCard,
        centeringOffset: centeringOffset,
        fitsInAvailableHeight: cardH <= availableHeightBelowSticky
      }
    });
  }, 1200);
});
'@
            $res = Eval-Js $runAudit $true
            $detailedReport[$u.lang][$vp.name] = $res
        }
    }

    $detailedReport | ConvertTo-Json -Depth 8 | Set-Content -Path "scratch/detailed_scroll_audit_results.json" -Encoding UTF8
    Write-Output "DETAILED_AUDIT_SUCCESS"

} finally {
    try { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "", [System.Threading.CancellationToken]::None).Wait() } catch {}
    Stop-Process -Id $chromeProc.Id -Force -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force $tempProfile -ErrorAction SilentlyContinue
    try { $null = Invoke-WebRequest -Uri "http://localhost:$port/quit" -UseBasicParsing -TimeoutSec 2 } catch {}
    if (-not $serverProc.HasExited) { Stop-Process -Id $serverProc.Id -Force }
}
