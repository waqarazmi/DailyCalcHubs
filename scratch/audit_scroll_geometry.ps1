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
$tempProfile = Join-Path $env:TEMP ("chrome_scroll_audit_" + [System.Guid]::NewGuid().ToString("N"))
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
        @{ name = "Mobile_375x667"; w = 375; h = 667; mob = $true }
    )

    $urls = @(
        @{ lang = "EN"; url = "http://localhost:$port/contact/" },
        @{ lang = "AR"; url = "http://localhost:$port/ar/contact/" }
    )

    $geometryReport = [ordered]@{}

    foreach ($u in $urls) {
        $geometryReport[$u.lang] = [ordered]@{}

        foreach ($vp in $viewports) {
            Write-Output "Testing $($u.lang) on $($vp.name)..."
            Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = $vp.w; height = $vp.h; deviceScaleFactor = 1; mobile = $vp.mob } | Out-Null
            Send-Cmd "Page.navigate" @{ url = $u.url } | Out-Null
            Start-Sleep -Seconds 2

            $prepScript = @'
(() => {
  const header = document.querySelector('.site-header');
  const breadcrumbs = document.querySelector('.breadcrumbs-section, .breadcrumbs-bar, .breadcrumb-bar');
  const form = document.getElementById('contactForm');
  const submitBtn = document.getElementById('submitBtn');
  const statusBox = document.getElementById('formStatusMsg');

  const headerCs = header ? window.getComputedStyle(header) : null;
  const breadcrumbsCs = breadcrumbs ? window.getComputedStyle(breadcrumbs) : null;

  const initialHeaderHeight = header ? header.offsetHeight : 0;
  const initialBreadcrumbsHeight = breadcrumbs ? breadcrumbs.offsetHeight : 0;
  const headerPosition = headerCs ? headerCs.position : 'none';
  const breadcrumbsPosition = breadcrumbsCs ? breadcrumbsCs.position : 'none';
  const breadcrumbsTop = breadcrumbsCs ? breadcrumbsCs.top : 'none';

  let totalStickyHeight = 0;
  if (headerPosition === 'sticky' || headerPosition === 'fixed') {
    totalStickyHeight += initialHeaderHeight;
  }
  if (breadcrumbsPosition === 'sticky' || breadcrumbsPosition === 'fixed') {
    totalStickyHeight += initialBreadcrumbsHeight;
  }

  submitBtn.scrollIntoView({ block: 'center' });
  const scrollYAtSubmit = Math.round(window.scrollY);

  document.getElementById('contactName').value = 'Audit Test';
  document.getElementById('contactEmail').value = 'audit@example.com';
  document.getElementById('contactCategory').selectedIndex = 0;
  document.getElementById('contactSubject').value = 'Remittance rates';
  document.getElementById('contactMsg').value = 'How frequently are currency rates updated on DailyCalcHubs?';

  return {
    viewport: { width: window.innerWidth, height: window.innerHeight },
    header: {
      height: initialHeaderHeight,
      position: headerPosition,
      zIndex: headerCs ? headerCs.zIndex : null
    },
    breadcrumbs: {
      height: initialBreadcrumbsHeight,
      position: breadcrumbsPosition,
      top: breadcrumbsTop,
      zIndex: breadcrumbsCs ? breadcrumbsCs.zIndex : null
    },
    totalStickyHeight: totalStickyHeight,
    scrollYAtSubmit: scrollYAtSubmit
  };
})()
'@
            $preData = Eval-Js $prepScript

            $trackScrollScript = @'
new Promise((resolve) => {
  window.scrollSamples = [];
  let isTracking = true;
  const startTime = performance.now();

  function onScroll() {
    if (!isTracking) return;
    window.scrollSamples.push({
      t: Math.round(performance.now() - startTime),
      y: Math.round(window.scrollY)
    });
  }
  window.addEventListener('scroll', onScroll, { passive: true });

  // Record initial point
  window.scrollSamples.push({ t: 0, y: Math.round(window.scrollY) });

  // Dispatch submit
  const form = document.getElementById('contactForm');
  const event = new Event('submit', { cancelable: true });
  form.dispatchEvent(event);

  setTimeout(() => {
    isTracking = false;
    window.removeEventListener('scroll', onScroll);

    const statusBox = document.getElementById('formStatusMsg');
    const boxRect = statusBox.getBoundingClientRect();
    const header = document.querySelector('.site-header');
    const breadcrumbs = document.querySelector('.breadcrumbs-section, .breadcrumbs-bar, .breadcrumb-bar');
    const headerRect = header ? header.getBoundingClientRect() : null;
    const breadcrumbsRect = breadcrumbs ? breadcrumbs.getBoundingClientRect() : null;

    const docHeight = document.documentElement.scrollHeight;
    const maxScrollY = docHeight - window.innerHeight;

    const cardHeight = statusBox.offsetHeight;
    const cardTop = boxRect.top;
    const cardBottom = boxRect.bottom;

    const visibleTop = Math.max(0, cardTop);
    const visibleBottom = Math.min(window.innerHeight, cardBottom);
    const visibleHeight = Math.max(0, visibleBottom - visibleTop);
    const percentVisible = Math.round((visibleHeight / cardHeight) * 100);

    const isTopClipped = cardTop < 0;
    const isBottomClipped = cardBottom > window.innerHeight;

    const headerBottom = headerRect ? headerRect.bottom : 0;
    const breadcrumbsBottom = breadcrumbsRect ? breadcrumbsRect.bottom : 0;
    const effectiveStickyBottom = Math.max(headerBottom, breadcrumbsBottom);

    const samples = window.scrollSamples || [];
    const firstSample = samples.length > 0 ? samples[0] : { t: 0, y: 0 };
    const lastSample = samples.length > 0 ? samples[samples.length - 1] : { t: 0, y: 0 };

    resolve({
      sampleCount: samples.length,
      firstSample: firstSample,
      lastSample: lastSample,
      totalScrollDurationMs: lastSample.t - firstSample.t,
      deltaY: lastSample.y - firstSample.y,
      startScrollY: firstSample.y,
      finalScrollY: Math.round(window.scrollY),
      maxPossibleScrollY: Math.round(maxScrollY),
      documentHeight: docHeight,
      cardGeometry: {
        height: cardHeight,
        rectTop: Math.round(cardTop),
        rectBottom: Math.round(cardBottom),
        visibleHeight: Math.round(visibleHeight),
        percentVisible: percentVisible,
        isTopClipped: isTopClipped,
        isBottomClipped: isBottomClipped
      },
      stickyOverlap: {
        headerBottom: Math.round(headerBottom),
        breadcrumbsBottom: Math.round(breadcrumbsBottom),
        effectiveStickyBottom: Math.round(effectiveStickyBottom),
        cardClearanceBelowHeader: Math.round(cardTop - headerBottom),
        cardClearanceBelowBreadcrumbs: Math.round(cardTop - breadcrumbsBottom),
        cardClearanceBelowEffectiveSticky: Math.round(cardTop - effectiveStickyBottom),
        isCoveredByHeader: cardTop < headerBottom,
        isCoveredByBreadcrumbs: cardTop < breadcrumbsBottom
      }
    });
  }, 1200);
});
'@
            $scrollAnalysis = Eval-Js $trackScrollScript $true

            $entry = [ordered]@{
                Preparation = $preData
                Execution = $scrollAnalysis
            }
            $geometryReport[$u.lang][$vp.name] = $entry
        }
    }

    $geometryReport | ConvertTo-Json -Depth 8 | Set-Content -Path "scratch/scroll_geometry_results.json" -Encoding UTF8
    Write-Output "GEOMETRY_AUDIT_SUCCESS"

} finally {
    try { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "", [System.Threading.CancellationToken]::None).Wait() } catch {}
    Stop-Process -Id $chromeProc.Id -Force -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force $tempProfile -ErrorAction SilentlyContinue
    try { $null = Invoke-WebRequest -Uri "http://localhost:$port/quit" -UseBasicParsing -TimeoutSec 2 } catch {}
    if (-not $serverProc.HasExited) { Stop-Process -Id $serverProc.Id -Force }
}
