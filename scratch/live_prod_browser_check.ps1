param(
    [int]$cdpPort = 9993
)

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
$liveResultsFile = Join-Path $artifactDir "live_production_success_card_results.json"

# Start Chrome
$tempProfile = Join-Path $env:TEMP ("chrome_live_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null
$chromeProc = Start-Process "C:\Program Files\Google\Chrome\Application\chrome.exe" -ArgumentList @(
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

    function Eval-Js($expr) {
        $evalRes = Send-Cmd "Runtime.evaluate" @{ expression = $expr; returnByValue = $true }
        if ($evalRes.result -and $evalRes.result.result -and ($evalRes.result.result.value -ne $null)) {
            return $evalRes.result.result.value
        } elseif ($evalRes.result -and ($evalRes.result.value -ne $null)) {
            return $evalRes.result.value
        }
        return $null
    }

    Send-Cmd "Page.enable" | Out-Null
    Send-Cmd "Runtime.enable" | Out-Null
    Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 1280; height = 900; deviceScaleFactor = 1; mobile = $false } | Out-Null

    $results = @{
        EnglishLive = @{}
        ArabicLive = @{}
    }

    # 1. English Live Production Check
    Send-Cmd "Page.navigate" @{ url = "https://dailycalchubs.com/contact/" } | Out-Null
    Start-Sleep -Seconds 3

    # Switch to Dark Mode on Live Site
    Eval-Js "document.documentElement.setAttribute('data-theme', 'dark')" | Out-Null

    # Inject Success Card in DOM (safe client-side render only)
    $injectLive = @'
(() => {
  const statusBox = document.getElementById('formStatusMsg');
  statusBox.className = 'form-status success';
  statusBox.innerHTML = `
    <div class="status-badge-row">
      <div><i class="fas fa-circle-check"></i> <strong>Message received successfully.</strong></div>
      <span class="ticket-id-tag">Ticket: DCH-LIVE-20261109</span>
    </div>
    <p style="margin-bottom: 8px;">Thank you for contacting DailyCalcHubs. An automatic confirmation has been dispatched immediately to your email (<strong>visitor@example.com</strong>).</p>
    <p style="margin-bottom: 0;">We aim to respond within 1 business day when further review is required.</p>
    <div class="ai-grounded-card">
      <div class="ai-grounded-head">
        <span><i class="fas fa-wand-magic-sparkles"></i> Automated First-Line Guidance: Live Currency Corridor</span>
        <span class="ai-verified-badge" style="font-size: 11px; background: #dcfce7; color: #15803d; padding: 2px 8px; border-radius: 12px;">Verified Knowledge</span>
      </div>
      <div class="ai-grounded-text">DailyCalcHubs provides live currency indicators.</div>
      <a href="/saudi-remittance-calculator/" class="ai-grounded-link">Open Calculator <i class="fas fa-arrow-right"></i></a>
    </div>
  `;
  statusBox.style.display = 'block';

  // Test scroll
  const header = document.querySelector('.site-header');
  const headerHeight = header ? header.offsetHeight : 71;
  const targetOffset = headerHeight + 24;
  const boxRect = statusBox.getBoundingClientRect();
  const targetY = boxRect.top + window.pageYOffset - targetOffset;
  window.scrollTo({ top: Math.max(0, targetY), behavior: 'instant' });

  const csBox = window.getComputedStyle(statusBox);
  const p = statusBox.querySelector('p');
  const csP = window.getComputedStyle(p);
  const pStrong = p.querySelector('strong');
  const csStrong = window.getComputedStyle(pStrong);
  const gHead = statusBox.querySelector('.ai-grounded-head');
  const csGHead = window.getComputedStyle(gHead);
  const finalRect = statusBox.getBoundingClientRect();

  return {
    boxBg: csBox.backgroundColor,
    boxColor: csBox.color,
    pColor: csP.color,
    pStrongColor: csStrong.color,
    groundedHeadColor: csGHead.color,
    boxTop: finalRect.top,
    headerHeight,
    isBoxBelowHeader: (finalRect.top >= headerHeight),
    clearance: (finalRect.top - headerHeight)
  };
})()
'@
    $results.EnglishLive = Eval-Js $injectLive
    $ssLiveEn = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "live_prod_contact_en_dark.png"), [System.Convert]::FromBase64String($ssLiveEn.result.data))

    # 2. Arabic Live Production Check
    Send-Cmd "Page.navigate" @{ url = "https://dailycalchubs.com/ar/contact/" } | Out-Null
    Start-Sleep -Seconds 3

    Eval-Js "document.documentElement.setAttribute('data-theme', 'dark')" | Out-Null

    $injectLiveAr = @'
(() => {
  const statusBox = document.getElementById('formStatusMsg');
  statusBox.className = 'form-status success';
  statusBox.innerHTML = `
    <div class="status-badge-row">
      <div><i class="fas fa-circle-check"></i> <strong>تم استلام رسالتك بنجاح.</strong></div>
      <span class="ticket-id-tag">رقم التذكرة: DCH-LIVE-20261109</span>
    </div>
    <p style="margin-bottom: 8px;">شكراً لتواصلك معنا. تم إرسال تأكيد تلقائي فوراً إلى بريدك الإلكتروني (<strong>visitor@example.com</strong>).</p>
    <p style="margin-bottom: 0;">نحرص على الرد خلال يوم عمل واحد.</p>
    <div class="ai-grounded-card">
      <div class="ai-grounded-head">
        <span><i class="fas fa-wand-magic-sparkles"></i> إرشاد فوري مؤتمت</span>
        <span class="ai-verified-badge" style="font-size: 11px; background: #dcfce7; color: #15803d; padding: 2px 8px; border-radius: 12px;">معلومات موثقة</span>
      </div>
      <div class="ai-grounded-text">بيانات دقيقة ومحدثة.</div>
      <a href="/ar/saudi-remittance-calculator/" class="ai-grounded-link">فتح الحاسبة <i class="fas fa-arrow-left"></i></a>
    </div>
  `;
  statusBox.style.display = 'block';

  const header = document.querySelector('.site-header');
  const headerHeight = header ? header.offsetHeight : 71;
  const targetOffset = headerHeight + 24;
  const boxRect = statusBox.getBoundingClientRect();
  const targetY = boxRect.top + window.pageYOffset - targetOffset;
  window.scrollTo({ top: Math.max(0, targetY), behavior: 'instant' });

  const csBox = window.getComputedStyle(statusBox);
  const p = statusBox.querySelector('p');
  const csP = window.getComputedStyle(p);
  const pStrong = p.querySelector('strong');
  const csStrong = window.getComputedStyle(pStrong);
  const gHead = statusBox.querySelector('.ai-grounded-head');
  const csGHead = window.getComputedStyle(gHead);
  const finalRect = statusBox.getBoundingClientRect();

  return {
    boxBg: csBox.backgroundColor,
    boxColor: csBox.color,
    pColor: csP.color,
    pStrongColor: csStrong.color,
    groundedHeadColor: csGHead.color,
    boxTop: finalRect.top,
    headerHeight,
    isBoxBelowHeader: (finalRect.top >= headerHeight),
    clearance: (finalRect.top - headerHeight)
  };
})()
'@
    $results.ArabicLive = Eval-Js $injectLiveAr
    $ssLiveAr = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "live_prod_contact_ar_dark.png"), [System.Convert]::FromBase64String($ssLiveAr.result.data))

    Write-Output "LIVE_BROWSER_RESULTS:"
    Write-Output ($results | ConvertTo-Json -Depth 4)
    $results | ConvertTo-Json -Depth 4 | Set-Content -Path $liveResultsFile -Encoding UTF8

} finally {
    try { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "", [System.Threading.CancellationToken]::None).Wait() } catch {}
    Stop-Process -Id $chromeProc.Id -Force -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force $tempProfile -ErrorAction SilentlyContinue
}
