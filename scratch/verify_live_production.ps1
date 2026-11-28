param(
    [int]$cdpPort = 9996
)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
$resultsFile = Join-Path $artifactDir "live_production_regression_results.json"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$cdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_live_prod_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null
$chromeProc = Start-Process $chromePath -ArgumentList @(
    "--remote-debugging-port=$cdpPort",
    "--user-data-dir=$tempProfile",
    "--headless=new",
    "about:blank"
) -PassThru
Start-Sleep -Seconds 2

$liveResults = [ordered]@{
    EnglishProduction = @{}
    ArabicProduction = @{}
}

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

    $inspectFn = @'
window.getCardDetails = function() {
  const statusBox = document.getElementById('formStatusMsg');
  const header = document.querySelector('.site-header');
  const headerHeight = header ? header.offsetHeight : 71;
  const boxRect = statusBox ? statusBox.getBoundingClientRect() : null;
  const grounded = statusBox ? statusBox.querySelector('.ai-grounded-card') : null;
  const escalation = statusBox ? statusBox.querySelector('.ai-escalation-card') : null;
  const ticketTag = statusBox ? statusBox.querySelector('.ticket-id-tag') : null;
  const titleStrong = statusBox ? statusBox.querySelector('.status-badge-row strong') : null;
  const verifiedBadge = grounded ? grounded.querySelector('.ai-verified-badge') : null;
  const linkEl = grounded ? grounded.querySelector('.ai-grounded-link') : null;
  const textEl = grounded ? grounded.querySelector('.ai-grounded-text') : null;

  return {
    isDisplayed: statusBox && statusBox.style.display === 'block',
    statusBoxClass: statusBox ? statusBox.className : '',
    ticketIdText: ticketTag ? ticketTag.textContent.trim() : '',
    titleText: titleStrong ? titleStrong.textContent.trim() : '',
    paragraphs: statusBox ? Array.from(statusBox.querySelectorAll('p')).map(p => p.textContent.trim()) : [],
    hasGroundedCard: !!grounded,
    groundedHeadText: grounded ? grounded.querySelector('.ai-grounded-head').textContent.trim() : '',
    hasVerifiedBadge: !!verifiedBadge,
    verifiedBadgeText: verifiedBadge ? verifiedBadge.textContent.trim() : '',
    groundedText: textEl ? textEl.textContent.trim() : '',
    groundedHref: linkEl ? linkEl.getAttribute('href') : '',
    groundedLinkText: linkEl ? linkEl.textContent.trim() : '',
    scroll: {
      windowScrollY: window.scrollY,
      headerHeight: headerHeight,
      boxTop: boxRect ? boxRect.top : null,
      clearanceAboveHeader: boxRect ? (boxRect.top - headerHeight) : null,
      isFullyBelowHeader: boxRect ? (boxRect.top >= headerHeight) : false
    }
  };
};
'@

    # =========================================================================
    # LIVE PRODUCTION ENGLISH
    # =========================================================================
    Write-Output "Verifying LIVE Production English: https://dailycalchubs.com/contact/ ..."
    Send-Cmd "Page.navigate" @{ url = "https://dailycalchubs.com/contact/" } | Out-Null
    Start-Sleep -Seconds 4
    Eval-Js $inspectFn | Out-Null
    Eval-Js "localStorage.clear(); document.documentElement.setAttribute('data-theme', 'dark'); window.scrollTo(0, 500);" | Out-Null

    $submitLiveEn = @'
(async () => {
  document.getElementById('contactName').value = 'Live Test User';
  document.getElementById('contactEmail').value = 'live.test@example.com';
  document.getElementById('contactCategory').value = 'Calculator Feedback';
  document.getElementById('contactSubject').value = 'Remittance Calculator exchange rates update frequency';
  document.getElementById('contactMsg').value = 'Can you clarify how frequently currency rates are refreshed on the Saudi Remittance calculator?';

  const form = document.getElementById('contactForm');
  const event = new Event('submit', { cancelable: true });
  form.dispatchEvent(event);
})()
'@
    Eval-Js $submitLiveEn | Out-Null
    Start-Sleep -Seconds 4

    $enLiveDetails = Eval-Js "window.getCardDetails()"
    $liveResults.EnglishProduction = $enLiveDetails
    $ssEn = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "live_prod_reg_en_dark.png"), [System.Convert]::FromBase64String($ssEn.result.data))
    Write-Output "Live EN Card Captured: hasGrounded=$($enLiveDetails.hasGroundedCard), clearance=$($enLiveDetails.scroll.clearanceAboveHeader)"

    # =========================================================================
    # LIVE PRODUCTION ARABIC
    # =========================================================================
    Write-Output "Verifying LIVE Production Arabic: https://dailycalchubs.com/ar/contact/ ..."
    Send-Cmd "Page.navigate" @{ url = "https://dailycalchubs.com/ar/contact/" } | Out-Null
    Start-Sleep -Seconds 4
    Eval-Js $inspectFn | Out-Null
    Eval-Js "localStorage.clear(); document.documentElement.setAttribute('data-theme', 'dark'); window.scrollTo(0, 500);" | Out-Null

    $submitLiveAr = @'
(async () => {
  document.getElementById('contactName').value = '\u0645\u0633\u062A\u062E\u062F\u0645 \u062A\u062C\u0631\u064A\u0628\u064A';
  document.getElementById('contactEmail').value = 'live.ar@example.com';
  document.getElementById('contactCategory').selectedIndex = 0;
  document.getElementById('contactSubject').value = '\u062A\u062D\u0648\u064A\u0644 \u0627\u0644\u0623\u0645\u0648\u0627\u0644 \u0648\u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u0635\u0631\u0641';
  document.getElementById('contactMsg').value = '\u0643\u064A\u0641 \u064A\u062A\u0645 \u062A\u062D\u062F\u064A\u062B \u0623\u0633\u0639\u0627\u0631 \u0635\u0631\u0641 \u0627\u0644\u0631\u064A\u0627\u0644 \u0627\u0644\u0633\u0639\u0648\u062F\u064A \u0641\u064A \u062D\u0627\u0633\u0628\u0629 \u062A\u062D\u0648\u064A\u0644 \u0627\u0644\u0623\u0645\u0648\u0627\u0644\u061F';

  const form = document.getElementById('contactForm');
  const event = new Event('submit', { cancelable: true });
  form.dispatchEvent(event);
})()
'@
    Eval-Js $submitLiveAr | Out-Null
    Start-Sleep -Seconds 4

    $arLiveDetails = Eval-Js "window.getCardDetails()"
    $liveResults.ArabicProduction = $arLiveDetails
    $ssAr = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "live_prod_reg_ar_dark.png"), [System.Convert]::FromBase64String($ssAr.result.data))
    Write-Output "Live AR Card Captured: hasGrounded=$($arLiveDetails.hasGroundedCard), clearance=$($arLiveDetails.scroll.clearanceAboveHeader)"

} finally {
    try { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "", [System.Threading.CancellationToken]::None).Wait() } catch {}
    Stop-Process -Id $chromeProc.Id -Force -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force $tempProfile -ErrorAction SilentlyContinue
}

$liveResults | ConvertTo-Json -Depth 8 | Set-Content -Path $resultsFile -Encoding UTF8
Write-Output "LIVE_VERIFICATION_COMPLETE: $resultsFile"
