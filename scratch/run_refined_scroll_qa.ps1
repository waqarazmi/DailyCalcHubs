param(
    [int]$port = 15690,
    [int]$cdpPort = 9997
)
$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$cdpPort*" } | Stop-Process -Force } catch {}

# Start local test server
$serverProc = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File scratch/server_runner.ps1 -port $port" -PassThru
Start-Sleep -Seconds 2

# Start Chrome in headless mode
$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_refined_scroll_qa_" + [System.Guid]::NewGuid().ToString("N"))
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

    $qaResults = [ordered]@{}
    $qaResults["viewports"] = [ordered]@{}

    foreach ($u in $urls) {
        $qaResults["viewports"][$u.lang] = [ordered]@{}

        foreach ($vp in $viewports) {
            Write-Output "Testing $($u.lang) on $($vp.name)..."
            Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = $vp.w; height = $vp.h; deviceScaleFactor = 1; mobile = $vp.mob } | Out-Null
            Send-Cmd "Page.navigate" @{ url = $u.url } | Out-Null
            Start-Sleep -Seconds 2

            Eval-Js "localStorage.clear();" | Out-Null

            $runTest = @'
new Promise((resolve) => {
  const header = document.querySelector('.site-header');
  const breadcrumbs = document.querySelector('.breadcrumbs-section, .breadcrumbs-bar, .breadcrumb-bar');
  const submitBtn = document.getElementById('submitBtn');

  // Fill form
  document.getElementById('contactName').value = 'Auditor QA';
  document.getElementById('contactEmail').value = 'qa@example.com';
  document.getElementById('contactCategory').selectedIndex = 0;
  document.getElementById('contactSubject').value = 'Test Subject';
  document.getElementById('contactMsg').value = 'Testing smooth scrolling behavior in refined build.';

  // Scroll submit button to center to simulate user clicking near bottom of form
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

  // Allow animation to complete (750ms nominal + 250ms buffer)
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

    // Check heading & ticket ID element visibility
    const headingElem = statusBox.querySelector('h3, .form-status-title, strong');
    const ticketElem = statusBox.querySelector('.ticket-id-badge, [id*="TicketId"], strong');
    const headingRect = headingElem ? headingElem.getBoundingClientRect() : null;
    const ticketRect = ticketElem ? ticketElem.getBoundingClientRect() : null;

    const headingVisible = headingRect ? (headingRect.top >= effectiveStickyBottom && headingRect.bottom <= vpH) : true;
    const ticketVisible = ticketRect ? (ticketRect.top >= effectiveStickyBottom && ticketRect.bottom <= vpH) : true;

    // Check ease-out profile: velocity should decline in the 2nd half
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

    resolve({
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
        isCubicEaseOut: (firstHalfDy > secondHalfDy) // In ease-out, early travel is greater than late travel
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
            $result = Eval-Js $runTest $true
            $qaResults["viewports"][$u.lang][$vp.name] = $result

            # Take screenshot of final position on Desktop 1440x900 and Mobile 390x844
            if ($vp.name -eq "Desktop_1440x900" -or $vp.name -eq "Mobile_390x844") {
                $ssData = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
                if ($ssData.result -and $ssData.result.data) {
                    $ssBytes = [System.Convert]::FromBase64String($ssData.result.data)
                    $ssName = "qa_refined_scroll_$($u.lang.ToLower())_$($vp.name.ToLower()).png"
                    [System.IO.File]::WriteAllBytes((Join-Path "scratch" $ssName), $ssBytes)
                    [System.IO.File]::WriteAllBytes((Join-Path "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52" $ssName), $ssBytes)
                }
            }
        }
    }

    # -------------------------------------------------------------
    # Reduced Motion Test
    # -------------------------------------------------------------
    Write-Output "Testing prefers-reduced-motion..."
    Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 1440; height = 900; deviceScaleFactor = 1; mobile = $false } | Out-Null
    Send-Cmd "Emulation.setEmulatedMedia" @{ features = @(@{ name = "prefers-reduced-motion"; value = "reduce" }) } | Out-Null
    Send-Cmd "Page.navigate" @{ url = "http://localhost:$port/contact/" } | Out-Null
    Start-Sleep -Seconds 2
    Eval-Js "localStorage.clear();" | Out-Null

    $reducedMotionTest = @'
new Promise((resolve) => {
  document.getElementById('contactName').value = 'Auditor Reduced Motion';
  document.getElementById('contactEmail').value = 'qa@example.com';
  document.getElementById('contactCategory').selectedIndex = 0;
  document.getElementById('contactSubject').value = 'Test Subject';
  document.getElementById('contactMsg').value = 'Testing reduced motion.';

  document.getElementById('submitBtn').scrollIntoView({ block: 'center' });
  const startY = Math.round(window.scrollY);

  const startT = performance.now();
  let scrollCount = 0;
  function onScroll() { scrollCount++; }
  window.addEventListener('scroll', onScroll, { passive: true });

  const form = document.getElementById('contactForm');
  form.dispatchEvent(new Event('submit', { cancelable: true }));

  setTimeout(() => {
    window.removeEventListener('scroll', onScroll);
    const finalY = Math.round(window.scrollY);
    const elapsed = Math.round(performance.now() - startT);
    resolve({
      reducedMotionRespected: (scrollCount <= 3), // Instant jump produces 1-2 scroll events, not 40-50
      startY: startY,
      finalY: finalY,
      travel: finalY - startY,
      scrollCount: scrollCount
    });
  }, 400);
});
'@
    $qaResults["reducedMotion"] = Eval-Js $reducedMotionTest $true

    # -------------------------------------------------------------
    # Negative Validation Test (empty fields)
    # -------------------------------------------------------------
    Write-Output "Testing negative validation (empty fields)..."
    Send-Cmd "Emulation.setEmulatedMedia" @{ features = @() } | Out-Null
    Send-Cmd "Page.navigate" @{ url = "http://localhost:$port/contact/" } | Out-Null
    Start-Sleep -Seconds 2
    Eval-Js "localStorage.clear();" | Out-Null

    $negativeTest = @'
(() => {
  document.getElementById('submitBtn').scrollIntoView({ block: 'center' });
  const startY = Math.round(window.scrollY);

  // Submit completely empty form
  const form = document.getElementById('contactForm');
  form.dispatchEvent(new Event('submit', { cancelable: true }));

  const afterY = Math.round(window.scrollY);
  const statusBox = document.getElementById('formStatusMsg');
  return {
    startY: startY,
    afterY: afterY,
    didNotScroll: (startY === afterY),
    cardHidden: (statusBox.style.display === 'none' || statusBox.style.display === '')
  };
})()
'@
    $qaResults["negativeValidation"] = Eval-Js $negativeTest $false

    # -------------------------------------------------------------
    # Fallback (Catch Path) Scroll Test
    # -------------------------------------------------------------
    Write-Output "Testing fallback (catch path) scrolling..."
    Send-Cmd "Page.navigate" @{ url = "http://localhost:$port/contact/" } | Out-Null
    Start-Sleep -Seconds 2
    Eval-Js "localStorage.clear();" | Out-Null

    $fallbackTest = @'
new Promise((resolve) => {
  // Force network fetch to fail to trigger catch block
  window.fetch = () => Promise.reject(new Error("Simulated network outage"));

  document.getElementById('contactName').value = 'Auditor Fallback';
  document.getElementById('contactEmail').value = 'qa@example.com';
  document.getElementById('contactCategory').selectedIndex = 0;
  document.getElementById('contactSubject').value = 'Test Catch';
  document.getElementById('contactMsg').value = 'Testing scroll in fallback error catch path.';

  document.getElementById('submitBtn').scrollIntoView({ block: 'center' });
  const startY = Math.round(window.scrollY);

  let scrollEvents = 0;
  window.addEventListener('scroll', () => { scrollEvents++; }, { passive: true });

  const form = document.getElementById('contactForm');
  form.dispatchEvent(new Event('submit', { cancelable: true }));

  setTimeout(() => {
    const statusBox = document.getElementById('formStatusMsg');
    const header = document.querySelector('.site-header');
    const breadcrumbs = document.querySelector('.breadcrumbs-section, .breadcrumbs-bar, .breadcrumb-bar');
    const hB = header ? header.getBoundingClientRect().bottom : 0;
    const bB = breadcrumbs ? breadcrumbs.getBoundingClientRect().bottom : 0;
    const stickyB = Math.max(hB, bB);
    const boxRect = statusBox.getBoundingClientRect();

    resolve({
      finalY: Math.round(window.scrollY),
      travel: Math.round(window.scrollY) - startY,
      scrollEvents: scrollEvents,
      cardDisplayed: (statusBox.style.display === 'block'),
      clearanceAboveToSticky: Math.round(boxRect.top - stickyB)
    });
  }, 1050);
});
'@
    $qaResults["catchPath"] = Eval-Js $fallbackTest $true

    $outJson = $qaResults | ConvertTo-Json -Depth 10
    $outJson | Set-Content "scratch/refined_scroll_qa_results.json" -Encoding UTF8
    $outJson | Set-Content "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\refined_scroll_qa_results.json" -Encoding UTF8

    Write-Output "QA Completed Successfully! Results saved."
}
finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    if ($chromeProc -and -not $chromeProc.HasExited) { Stop-Process -Id $chromeProc.Id -Force }
    if ($serverProc -and -not $serverProc.HasExited) { Stop-Process -Id $serverProc.Id -Force }
    if (Test-Path $tempProfile) { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue }
}
