param(
    [int]$port = 15690,
    [int]$cdpPort = 9994
)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
$qaResultsFile = Join-Path $artifactDir "contact_regression_qa_results.json"

# Kill lingering chrome
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$cdpPort*" } | Stop-Process -Force } catch {}

# 1. Start Server
$serverProc = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File scratch/server_runner.ps1 -port $port" -PassThru
Start-Sleep -Seconds 2

# 2. Start Chrome
$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_reg_qa_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null
$chromeProc = Start-Process $chromePath -ArgumentList @(
    "--remote-debugging-port=$cdpPort",
    "--user-data-dir=$tempProfile",
    "--headless=new",
    "about:blank"
) -PassThru
Start-Sleep -Seconds 2

function Get-Luminance($r, $g, $b) {
    $r = $r / 255.0; $g = $g / 255.0; $b = $b / 255.0;
    $r = if ($r -le 0.03928) { $r / 12.92 } else { [Math]::Pow(($r + 0.055) / 1.055, 2.4) }
    $g = if ($g -le 0.03928) { $g / 12.92 } else { [Math]::Pow(($g + 0.055) / 1.055, 2.4) }
    $b = if ($b -le 0.03928) { $b / 12.92 } else { [Math]::Pow(($b + 0.055) / 1.055, 2.4) }
    return 0.2126 * $r + 0.7152 * $g + 0.0722 * $b
}

function Get-ContrastRatio($c1, $c2) {
    $l1 = Get-Luminance $c1[0] $c1[1] $c1[2]
    $l2 = Get-Luminance $c2[0] $c2[1] $c2[2]
    $lighter = [Math]::Max($l1, $l2)
    $darker = [Math]::Min($l1, $l2)
    return [Math]::Round(($lighter + 0.05) / ($darker + 0.05), 2)
}

function Parse-Rgb($colorStr) {
    if ($colorStr -and $colorStr -match 'rgba?\((\d+),\s*(\d+),\s*(\d+)') {
        return @([int]$matches[1], [int]$matches[2], [int]$matches[3])
    }
    return @(0, 0, 0)
}

$results = [ordered]@{
    EnglishTests = @{}
    ArabicTests = @{}
    NegativeTests = @{}
    ResponsiveTests = @{}
    ContrastVerification = @{}
}

try {
    $targets = Invoke-RestMethod "http://localhost:$cdpPort/json"
    $page = $targets | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    Write-Output "Connecting to CDP page: $($page.id)"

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

    # Inspect helper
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
  const escHead = escalation ? escalation.querySelector('.ai-escalation-head') : null;
  const escText = escalation ? escalation.querySelector('.ai-escalation-text') : null;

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
    hasEscalationCard: !!escalation,
    escalationHeadText: escHead ? escHead.textContent.trim() : '',
    escalationText: escText ? escText.textContent.trim() : '',
    scroll: {
      windowScrollY: window.scrollY,
      headerHeight: headerHeight,
      boxTop: boxRect ? boxRect.top : null,
      clearanceAboveHeader: boxRect ? (boxRect.top - headerHeight) : null,
      isFullyBelowHeader: boxRect ? (boxRect.top >= headerHeight) : false
    },
    styles: {
      boxBg: statusBox ? window.getComputedStyle(statusBox).backgroundColor : '',
      boxColor: statusBox ? window.getComputedStyle(statusBox).color : '',
      groundedBg: grounded ? window.getComputedStyle(grounded).backgroundColor : '',
      groundedColor: grounded ? window.getComputedStyle(grounded).color : '',
      badgeBg: verifiedBadge ? window.getComputedStyle(verifiedBadge).backgroundColor : '',
      badgeColor: verifiedBadge ? window.getComputedStyle(verifiedBadge).color : '',
      linkBg: linkEl ? window.getComputedStyle(linkEl).backgroundColor : '',
      linkColor: linkEl ? window.getComputedStyle(linkEl).color : '',
      escalationBg: escalation ? window.getComputedStyle(escalation).backgroundColor : '',
      escalationColor: escalation ? window.getComputedStyle(escalation).color : ''
    }
  };
};
'@

    # =========================================================================
    # ENGLISH TESTS
    # =========================================================================
    Write-Output "--- Testing English Contact Page ---"
    Send-Cmd "Page.navigate" @{ url = "http://localhost:$port/contact/" } | Out-Null
    Start-Sleep -Seconds 2
    Eval-Js $inspectFn | Out-Null

    # Test 1: Fallback with Safe Remittance Query
    Write-Output "Test 1: EN Fallback Safe Query..."
    Eval-Js "localStorage.clear(); document.documentElement.setAttribute('data-theme', 'dark'); window.scrollTo(0, 600);" | Out-Null
    $submitSafeEn = @'
(async () => {
  document.getElementById('contactName').value = 'Sarah Connor';
  document.getElementById('contactEmail').value = 'sarah@example.com';
  document.getElementById('contactCategory').value = 'Calculator Feedback';
  document.getElementById('contactSubject').value = 'Saudi Remittance Calculator exchange rates';
  document.getElementById('contactMsg').value = 'How frequently are the currency exchange rates updated on DailyCalcHubs for SAR to INR and SAR to PHP?';
  
  const form = document.getElementById('contactForm');
  const event = new Event('submit', { cancelable: true });
  form.dispatchEvent(event);
})()
'@
    Eval-Js $submitSafeEn | Out-Null
    Start-Sleep -Seconds 2

    $t1Details = Eval-Js "window.getCardDetails()"
    $results.EnglishTests["Fallback_Safe_Guidance"] = $t1Details
    $ss1 = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_reg_en_fallback_grounded_dark.png"), [System.Convert]::FromBase64String($ss1.result.data))

    # Test 2: Fallback with Escalation Query
    Write-Output "Test 2: EN Fallback Escalation Query..."
    Eval-Js "localStorage.clear(); window.scrollTo(0, 600);" | Out-Null
    $submitEscEn = @'
(async () => {
  document.getElementById('contactName').value = 'John Connor';
  document.getElementById('contactEmail').value = 'john@example.com';
  document.getElementById('contactCategory').value = 'Calculator Feedback';
  document.getElementById('contactSubject').value = 'Lawsuit dispute with employer';
  document.getElementById('contactMsg').value = 'I filed a legal court claim regarding unpaid end of service severance benefits and lawsuit.';
  
  const form = document.getElementById('contactForm');
  const event = new Event('submit', { cancelable: true });
  form.dispatchEvent(event);
})()
'@
    Eval-Js $submitEscEn | Out-Null
    Start-Sleep -Seconds 2

    $t2Details = Eval-Js "window.getCardDetails()"
    $results.EnglishTests["Fallback_Escalation"] = $t2Details
    $ss2 = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_reg_en_fallback_escalation_dark.png"), [System.Convert]::FromBase64String($ss2.result.data))

    # Test 3: Normal Success (Mocked Fetch 200 OK)
    Write-Output "Test 3: EN Normal Success Path (Mocked 200 OK)..."
    Eval-Js "localStorage.clear(); window.scrollTo(0, 600);" | Out-Null
    $mock200En = @'
(async () => {
  window.fetch = async () => ({
    ok: true,
    json: async () => ({ success: true, ticket_id: 'DCH-20261109-MOCKOK' })
  });
  document.getElementById('contactName').value = 'Kyle Reese';
  document.getElementById('contactEmail').value = 'kyle@example.com';
  document.getElementById('contactCategory').value = 'Calculator Feedback';
  document.getElementById('contactSubject').value = 'Saudi Remittance rates';
  document.getElementById('contactMsg').value = 'How often are the remittance exchange rates updated on DailyCalcHubs?';

  const form = document.getElementById('contactForm');
  const event = new Event('submit', { cancelable: true });
  form.dispatchEvent(event);
})()
'@
    Eval-Js $mock200En | Out-Null
    Start-Sleep -Seconds 2

    $t3Details = Eval-Js "window.getCardDetails()"
    $results.EnglishTests["Normal_Success_200"] = $t3Details

    # =========================================================================
    # ARABIC TESTS
    # =========================================================================
    Write-Output "--- Testing Arabic Contact Page ---"
    Send-Cmd "Page.navigate" @{ url = "http://localhost:$port/ar/contact/" } | Out-Null
    Start-Sleep -Seconds 2
    Eval-Js $inspectFn | Out-Null

    # Test 4: Fallback with Safe Remittance Query in Arabic
    Write-Output "Test 4: AR Fallback Safe Query..."
    Eval-Js "localStorage.clear(); document.documentElement.setAttribute('data-theme', 'dark'); window.scrollTo(0, 600);" | Out-Null
    $submitSafeAr = @'
(async () => {
  document.getElementById('contactName').value = '\u0641\u064A\u0635\u0644 \u0627\u0644\u062D\u0631\u0628\u064A';
  document.getElementById('contactEmail').value = 'faisal@example.com';
  document.getElementById('contactCategory').selectedIndex = 0;
  document.getElementById('contactSubject').value = '\u0623\u0633\u0639\u0627\u0631 \u062A\u062D\u0648\u064A\u0644 \u0627\u0644\u0631\u0648\u0627\u062A\u0628 \u0648\u0627\u0644\u0639\u0645\u0644\u0627\u062A';
  document.getElementById('contactMsg').value = '\u0643\u0645 \u0645\u0631\u0629 \u064A\u062A\u0645 \u062A\u062D\u062F\u064A\u062B \u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u0635\u0631\u0641 \u0648\u062A\u062D\u0648\u064A\u0644 \u0627\u0644\u0623\u0645\u0648\u0627\u0644 \u0639\u0644\u0649 \u0645\u0646\u0635\u0629 DailyCalcHubs\u061F';

  const form = document.getElementById('contactForm');
  const event = new Event('submit', { cancelable: true });
  form.dispatchEvent(event);
})()
'@
    Eval-Js $submitSafeAr | Out-Null
    Start-Sleep -Seconds 2

    $t4Details = Eval-Js "window.getCardDetails()"
    $results.ArabicTests["Fallback_Safe_Guidance"] = $t4Details
    $ss4 = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_reg_ar_fallback_grounded_dark.png"), [System.Convert]::FromBase64String($ss4.result.data))

    # Test 5: Fallback with Escalation Query in Arabic
    Write-Output "Test 5: AR Fallback Escalation Query..."
    Eval-Js "localStorage.clear(); window.scrollTo(0, 600);" | Out-Null
    $submitEscAr = @'
(async () => {
  document.getElementById('contactName').value = '\u0645\u062D\u0645\u062F \u0627\u0644\u0645\u0646\u0635\u0648\u0631';
  document.getElementById('contactEmail').value = 'mansoor@example.com';
  document.getElementById('contactCategory').selectedIndex = 0;
  document.getElementById('contactSubject').value = '\u0642\u0636\u064A\u0629 \u0639\u0645\u0627\u0644\u064A\u0629 \u0648\u0645\u062D\u0643\u0645\u0629';
  document.getElementById('contactMsg').value = '\u0644\u062F\u064A \u0646\u0632\u0627\u0639 \u0642\u0636\u0627\u0626\u064A \u0648\u062F\u0639\u0648\u0649 \u0641\u064A \u0627\u0644\u0645\u062D\u0643\u0645\u0629 \u0628\u062E\u0635\u0648\u0635 \u0645\u0643\u0627\u0641\u0623\u0629 \u0646\u0647\u0627\u064A\u0629 \u0627\u0644\u062E\u062F\u0645\u0629 \u0648\u0641\u0635\u0644 \u062A\u0639\u0633\u0641\u064A.';

  const form = document.getElementById('contactForm');
  const event = new Event('submit', { cancelable: true });
  form.dispatchEvent(event);
})()
'@
    Eval-Js $submitEscAr | Out-Null
    Start-Sleep -Seconds 2

    $t5Details = Eval-Js "window.getCardDetails()"
    $results.ArabicTests["Fallback_Escalation"] = $t5Details
    $ss5 = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_reg_ar_fallback_escalation_dark.png"), [System.Convert]::FromBase64String($ss5.result.data))

    # Test 6: Normal Success in Arabic (Mocked 200 OK)
    Write-Output "Test 6: AR Normal Success Path (Mocked 200 OK)..."
    Eval-Js "localStorage.clear(); window.scrollTo(0, 600);" | Out-Null
    $mock200Ar = @'
(async () => {
  window.fetch = async () => ({
    ok: true,
    json: async () => ({ success: true, ticket_id: 'DCH-20261109-MOCKOK-AR' })
  });
  document.getElementById('contactName').value = '\u0623\u062D\u0645\u062F \u0627\u0644\u0634\u0647\u0631\u064A';
  document.getElementById('contactEmail').value = 'ahmed@example.com';
  document.getElementById('contactCategory').selectedIndex = 0;
  document.getElementById('contactSubject').value = '\u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u062A\u062D\u0648\u064A\u0644';
  document.getElementById('contactMsg').value = '\u0643\u0645 \u0645\u0631\u0629 \u064A\u062A\u0645 \u062A\u062D\u062F\u064A\u062B \u0623\u0633\u0639\u0627\u0631 \u062A\u062D\u0648\u064A\u0644 \u0627\u0644\u0623\u0645\u0648\u0627\u0644 \u0639\u0644\u0649 \u0627\u0644\u0645\u0646\u0635\u0629\u061F';

  const form = document.getElementById('contactForm');
  const event = new Event('submit', { cancelable: true });
  form.dispatchEvent(event);
})()
'@
    Eval-Js $mock200Ar | Out-Null
    Start-Sleep -Seconds 2

    $t6Details = Eval-Js "window.getCardDetails()"
    $results.ArabicTests["Normal_Success_200"] = $t6Details

    # =========================================================================
    # RESPONSIVE SCROLL VERIFICATION ACROSS VIEWPORTS (With active confirmation card)
    # =========================================================================
    Write-Output "--- Testing Responsive Viewports ---"
    $vps = @(
        @{ name = "Desktop_1440"; w = 1440; h = 900; mob = $false },
        @{ name = "Desktop_1280"; w = 1280; h = 800; mob = $false },
        @{ name = "Mobile_390_iPhone12"; w = 390; h = 844; mob = $true },
        @{ name = "Mobile_375_iPhoneSE"; w = 375; h = 667; mob = $true },
        @{ name = "Mobile_360_Galaxy"; w = 360; h = 740; mob = $true }
    )

    foreach ($vp in $vps) {
        Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = $vp.w; height = $vp.h; deviceScaleFactor = 1; mobile = $vp.mob } | Out-Null
        Start-Sleep -Milliseconds 400

        $scrollCheck = Eval-Js @'
(() => {
  const header = document.querySelector('.site-header');
  const statusBox = document.getElementById('formStatusMsg');
  const headerHeight = header ? header.offsetHeight : 71;
  const targetOffset = headerHeight + 24;
  const boxRect = statusBox.getBoundingClientRect();
  const targetY = boxRect.top + window.pageYOffset - targetOffset;
  window.scrollTo({ top: Math.max(0, targetY), behavior: 'instant' });

  const finalRect = statusBox.getBoundingClientRect();
  return {
    headerHeight: headerHeight,
    targetOffset: targetOffset,
    statusBoxTop: finalRect.top,
    clearanceAboveHeader: finalRect.top - headerHeight,
    isFullyClearOfHeader: (finalRect.top >= headerHeight)
  };
})()
'@
        $results.ResponsiveTests[$vp.name] = $scrollCheck
    }

    # =========================================================================
    # NEGATIVE SCENARIOS
    # =========================================================================
    Write-Output "--- Testing Negative Scenarios ---"
    # Negative 1: Empty Form Submission
    $negEmpty = Eval-Js @'
(() => {
  document.getElementById('formStatusMsg').style.display = 'none';
  window.scrollTo(0, 500);
  const startY = window.scrollY;
  document.getElementById('contactName').value = '';
  document.getElementById('contactEmail').value = '';
  document.getElementById('contactMsg').value = '';

  const form = document.getElementById('contactForm');
  const event = new Event('submit', { cancelable: true });
  form.dispatchEvent(event);

  const postY = window.scrollY;
  const statusBox = document.getElementById('formStatusMsg');
  return {
    scrollYUnchanged: (startY === postY),
    statusBoxNotDisplayed: (statusBox.style.display === 'none' || statusBox.style.display === '')
  };
})()
'@
    $results.NegativeTests["EmptyFormSubmission"] = $negEmpty

    # Negative 2: Rate Limit / Cooldown
    $negCooldown = Eval-Js @'
(() => {
  document.getElementById('formStatusMsg').style.display = 'none';
  localStorage.setItem('dch_last_contact_time', String(Date.now()));
  window.scrollTo(0, 500);
  const startY = window.scrollY;

  document.getElementById('contactName').value = 'Spam Bot';
  document.getElementById('contactEmail').value = 'spam@example.com';
  document.getElementById('contactCategory').selectedIndex = 0;
  document.getElementById('contactSubject').value = 'Rate limit test';
  document.getElementById('contactMsg').value = 'This is a test message to trigger rate limit cooldown.';

  const form = document.getElementById('contactForm');
  const event = new Event('submit', { cancelable: true });
  form.dispatchEvent(event);

  const postY = window.scrollY;
  const statusBox = document.getElementById('formStatusMsg');
  return {
    scrollYUnchanged: (startY === postY),
    isRateLimitError: statusBox.className.includes('error'),
    errorText: statusBox.textContent.trim()
  };
})()
'@
    $results.NegativeTests["CooldownRateLimit"] = $negCooldown

    # Calculate contrast ratios in Night Mode
    Write-Output "Calculating contrast ratios..."
    $bgBox = Parse-Rgb $t1Details.styles.boxBg
    $bgGrounded = Parse-Rgb $t1Details.styles.groundedBg
    $bgEsc = Parse-Rgb $t2Details.styles.escalationBg

    $arBgBox = Parse-Rgb $t4Details.styles.boxBg
    $arBgGrounded = Parse-Rgb $t4Details.styles.groundedBg
    $arBgEsc = Parse-Rgb $t5Details.styles.escalationBg

    $contrastSummary = @{
        EN_StatusBox_TextContrast = Get-ContrastRatio (Parse-Rgb $t1Details.styles.boxColor) $bgBox
        EN_Grounded_Contrast = Get-ContrastRatio (Parse-Rgb $t1Details.styles.groundedColor) $bgGrounded
        EN_VerifiedBadge_Contrast = Get-ContrastRatio (Parse-Rgb $t1Details.styles.badgeColor) (Parse-Rgb $t1Details.styles.badgeBg)
        EN_Link_Contrast = Get-ContrastRatio (Parse-Rgb $t1Details.styles.linkColor) (Parse-Rgb $t1Details.styles.linkBg)
        EN_Escalation_Contrast = Get-ContrastRatio (Parse-Rgb $t2Details.styles.escalationColor) $bgEsc
        AR_StatusBox_TextContrast = Get-ContrastRatio (Parse-Rgb $t4Details.styles.boxColor) $arBgBox
        AR_Grounded_Contrast = Get-ContrastRatio (Parse-Rgb $t4Details.styles.groundedColor) $arBgGrounded
        AR_VerifiedBadge_Contrast = Get-ContrastRatio (Parse-Rgb $t4Details.styles.badgeColor) (Parse-Rgb $t4Details.styles.badgeBg)
        AR_Link_Contrast = Get-ContrastRatio (Parse-Rgb $t4Details.styles.linkColor) (Parse-Rgb $t4Details.styles.linkBg)
        AR_Escalation_Contrast = Get-ContrastRatio (Parse-Rgb $t5Details.styles.escalationColor) $arBgEsc
    }
    $results.ContrastVerification = $contrastSummary

} finally {
    try { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "", [System.Threading.CancellationToken]::None).Wait() } catch {}
    Stop-Process -Id $chromeProc.Id -Force -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force $tempProfile -ErrorAction SilentlyContinue
    try { $null = Invoke-WebRequest -Uri "http://localhost:$port/quit" -UseBasicParsing -TimeoutSec 2 } catch {}
    if (-not $serverProc.HasExited) { Stop-Process -Id $serverProc.Id -Force }
}

$results | ConvertTo-Json -Depth 8 | Set-Content -Path $qaResultsFile -Encoding UTF8
Write-Output "QA_COMPLETE: Results written to $qaResultsFile"
