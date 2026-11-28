param(
    [int]$cdpPort = 9995
)
$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$cdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_live_scroll_verify_" + [System.Guid]::NewGuid().ToString("N"))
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
        @{ name = "Mobile_390x844"; w = 390; h = 844; mob = $true }
    )

    $urls = @(
        @{ lang = "EN"; url = "https://dailycalchubs.com/contact/" },
        @{ lang = "AR"; url = "https://dailycalchubs.com/ar/contact/" }
    )

    $liveReport = [ordered]@{}

    foreach ($u in $urls) {
        $liveReport[$u.lang] = [ordered]@{}

        foreach ($vp in $viewports) {
            Write-Output "Live Verifying $($u.lang) on $($vp.name)..."
            Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = $vp.w; height = $vp.h; deviceScaleFactor = 1; mobile = $vp.mob } | Out-Null
            Send-Cmd "Page.navigate" @{ url = $u.url } | Out-Null
            Start-Sleep -Seconds 3

            Eval-Js "localStorage.clear();" | Out-Null

            $runLiveTest = @'
new Promise((resolve) => {
  // Mock fetch to avoid sending any real network requests or live emails
  window.fetch = () => Promise.resolve({
    ok: true,
    json: () => Promise.resolve({
      success: true,
      ticketId: 'DCH-LIVE-VERIFY-2026',
      responseTime: '10-30 minutes',
      guidance: {
        categoryTitle: 'Travel Calculator Assistance',
        lead: 'Our automated travel engine provides real-time SAR fare computations.',
        details: 'If your itinerary requires custom hotel split fees, refer to the booking tool.',
        toolUrl: '/travel-booking-calculator/',
        toolLabel: 'Open Travel Booking Calculator'
      }
    })
  });

  const header = document.querySelector('.site-header');
  const breadcrumbs = document.querySelector('.breadcrumbs-section, .breadcrumbs-bar, .breadcrumb-bar');
  const submitBtn = document.getElementById('submitBtn');

  // Fill form
  document.getElementById('contactName').value = 'Live Auditor';
  document.getElementById('contactEmail').value = 'auditor@example.com';
  document.getElementById('contactCategory').selectedIndex = 0;
  document.getElementById('contactSubject').value = 'Live Verification Subject';
  document.getElementById('contactMsg').value = 'Verifying live production smooth scrolling kinetics and sticky clearance.';

  // Scroll submit button to center to simulate natural user position
  submitBtn.scrollIntoView({ block: 'center' });
  const scrollYAtClick = Math.round(window.scrollY);

  // Set up high-resolution scroll logging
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

    const vpH = window.innerHeight;
    const vpW = window.innerWidth;
    const cardH = statusBox.offsetHeight;

    const hBottom = hRect ? hRect.bottom : 0;
    const bBottom = bRect ? bRect.bottom : 0;
    const effectiveStickyBottom = Math.max(hBottom, bBottom);

    const log = window.scrollLog || [];
    let maxVelocity = 0;
    for (let i = 1; i < log.length; i++) {
      const dt = log[i].t - log[i-1].t;
      const dy = Math.abs(log[i].y - log[i-1].y);
      if (dt > 0) {
        const v = Math.round((dy / dt) * 1000);
        if (v > maxVelocity) maxVelocity = v;
      }
    }

    const first = log.length > 0 ? log[0] : { t: 0, y: scrollYAtClick };
    const last = log.length > 0 ? log[log.length - 1] : { t: 0, y: Math.round(window.scrollY) };
    const duration = last.t - first.t;
    const travel = last.y - first.y;

    const clearanceAboveToSticky = Math.round(boxRect.top - effectiveStickyBottom);
    const spaceBelowCard = Math.round(vpH - boxRect.bottom);

    let firstHalfDy = 0;
    let secondHalfDy = 0;
    const halfTime = first.t + (duration / 2);
    for (let i = 1; i < log.length; i++) {
      const dy = Math.abs(log[i].y - log[i-1].y);
      if (log[i].t <= halfTime) {
        firstHalfDy += dy;
      } else {
        secondHalfDy += dy;
      }
    }

    // Check heading & ticket ID element visibility
    const headingElem = statusBox.querySelector('h3, .form-status-title, strong');
    const ticketElem = statusBox.querySelector('.ticket-id-badge, [id*="TicketId"], strong');
    const headingRect = headingElem ? headingElem.getBoundingClientRect() : null;
    const ticketRect = ticketElem ? ticketElem.getBoundingClientRect() : null;

    const headingVisible = headingRect ? (headingRect.top >= effectiveStickyBottom && headingRect.bottom <= vpH) : true;
    const ticketVisible = ticketRect ? (ticketRect.top >= effectiveStickyBottom && ticketRect.bottom <= vpH) : true;

    resolve({
      liveUrl: window.location.href,
      viewport: { width: vpW, height: vpH },
      kinetics: {
        startScrollY: scrollYAtClick,
        finalScrollY: Math.round(window.scrollY),
        travelDistancePx: travel,
        durationMs: duration,
        maxVelocityPxPerSec: maxVelocity,
        sampleCount: log.length,
        firstHalfTravel: firstHalfDy,
        secondHalfTravel: secondHalfDy,
        isCubicEaseOut: (firstHalfDy > secondHalfDy)
      },
      geometry: {
        effectiveStickyBottom: Math.round(effectiveStickyBottom),
        cardTop: Math.round(boxRect.top),
        cardBottom: Math.round(boxRect.bottom),
        cardHeight: cardH,
        clearanceAboveToSticky: clearanceAboveToSticky,
        spaceBelowCard: spaceBelowCard,
        headingFullyVisible: headingVisible,
        ticketFullyVisible: ticketVisible,
        noOcclusion: (clearanceAboveToSticky >= 0)
      }
    });
  }, 1050);
});
'@
            $result = Eval-Js $runLiveTest $true
            $liveReport[$u.lang][$vp.name] = $result

            # Capture live production screenshot
            $ssData = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
            if ($ssData.result -and $ssData.result.data) {
                $ssBytes = [System.Convert]::FromBase64String($ssData.result.data)
                $ssName = "live_prod_refined_scroll_$($u.lang.ToLower())_$($vp.name.ToLower()).png"
                [System.IO.File]::WriteAllBytes((Join-Path "scratch" $ssName), $ssBytes)
                [System.IO.File]::WriteAllBytes((Join-Path "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52" $ssName), $ssBytes)
            }
        }
    }

    $outJson = $liveReport | ConvertTo-Json -Depth 10
    $outJson | Set-Content "scratch/live_production_scroll_results.json" -Encoding UTF8
    $outJson | Set-Content "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\live_production_scroll_results.json" -Encoding UTF8

    Write-Output "Live Production Verification Completed Successfully! Results saved."
}
finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    if ($chromeProc -and -not $chromeProc.HasExited) { Stop-Process -Id $chromeProc.Id -Force }
    if (Test-Path $tempProfile) { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue }
}
