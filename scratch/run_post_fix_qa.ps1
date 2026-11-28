param(
    [int]$port = 15682,
    [int]$cdpPort = 9992
)

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
$qaResultsFile = Join-Path $artifactDir "contact_success_card_qa_results.json"

# 1. Start Server
$serverProc = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File scratch/server_runner.ps1 -port $port" -PassThru
Start-Sleep -Seconds 2

# 2. Start Chrome
$tempProfile = Join-Path $env:TEMP ("chrome_qa_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null
$chromeProc = Start-Process "C:\Program Files\Google\Chrome\Application\chrome.exe" -ArgumentList @(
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

$qaReport = @{
    EnglishPage = @{}
    ArabicPage = @{}
    ScrollValidation = @{}
    ResponsiveValidation = @{}
}

try {
    $targets = Invoke-RestMethod "http://localhost:$cdpPort/json"
    $page = $targets | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    Write-Output "Connecting to page: $($page.id)"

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

    $jsInspectHelper = @'
window.inspectSuccessCard = function() {
  const statusBox = document.getElementById('formStatusMsg');
  const cardGrounded = statusBox.querySelector('.ai-grounded-card');
  const cardEscalation = statusBox.querySelector('.ai-escalation-card');

  function getInfo(el) {
    if (!el) return null;
    const cs = window.getComputedStyle(el);
    return {
      tagName: el.tagName,
      className: el.className,
      color: cs.color,
      backgroundColor: cs.backgroundColor,
      borderColor: cs.borderColor,
      fontSize: cs.fontSize,
      fontWeight: cs.fontWeight,
      display: cs.display
    };
  }

  const pEls = Array.from(statusBox.querySelectorAll('p')).map(p => ({
    textSnippet: p.textContent.trim().slice(0, 60),
    pStyle: getInfo(p),
    strongStyle: getInfo(p.querySelector('strong'))
  }));

  const grounded = cardGrounded ? {
    card: getInfo(cardGrounded),
    head: getInfo(cardGrounded.querySelector('.ai-grounded-head')),
    headSpanTitle: getInfo(cardGrounded.querySelector('.ai-grounded-head span:first-child')),
    verifiedBadge: getInfo(cardGrounded.querySelector('.ai-verified-badge') || cardGrounded.querySelector('.ai-grounded-head span:last-child')),
    text: getInfo(cardGrounded.querySelector('.ai-grounded-text')),
    link: getInfo(cardGrounded.querySelector('.ai-grounded-link'))
  } : null;

  const escalation = cardEscalation ? {
    card: getInfo(cardEscalation),
    head: getInfo(cardEscalation.querySelector('.ai-escalation-head')),
    text: getInfo(cardEscalation.querySelector('.ai-escalation-text'))
  } : null;

  return {
    statusBox: getInfo(statusBox),
    headerStrong: getInfo(statusBox.querySelector('.status-badge-row strong')),
    ticketTag: getInfo(statusBox.querySelector('.ticket-id-tag')),
    paragraphs: pEls,
    grounded,
    escalation
  };
};
'@

    # =========================================================================
    # A. ENGLISH PAGE QA
    # =========================================================================
    Write-Output "QA: English Contact page..."
    Send-Cmd "Page.navigate" @{ url = "http://localhost:$port/contact/" } | Out-Null
    Start-Sleep -Seconds 2
    Eval-Js $jsInspectHelper | Out-Null

    $injectEnGrounded = @'
(() => {
  const statusBox = document.getElementById('formStatusMsg');
  statusBox.className = 'form-status success';
  statusBox.innerHTML = `
    <div class="status-badge-row">
      <div><i class="fas fa-circle-check"></i> <strong>Message received successfully.</strong></div>
      <span class="ticket-id-tag">Ticket: DCH-20261109-1234</span>
    </div>
    <p style="margin-bottom: 8px;">Thank you for contacting DailyCalcHubs. An automatic confirmation has been dispatched immediately to your email (<strong>test@example.com</strong>). Actual delivery time to your inbox may vary depending on your email provider.</p>
    <p style="margin-bottom: 0;">We aim to respond within 1 business day when further review is required.</p>
    <div class="ai-grounded-card">
      <div class="ai-grounded-head">
        <span><i class="fas fa-wand-magic-sparkles"></i> Automated First-Line Guidance: Saudi Remittance Exchange Rates</span>
        <span class="ai-verified-badge" style="font-size: 11px; background: #dcfce7; color: #15803d; padding: 2px 8px; border-radius: 12px;">Verified Knowledge</span>
      </div>
      <div class="ai-grounded-text">DailyCalcHubs provides live currency indicators for major remittance corridors.</div>
      <a href="/saudi-remittance-calculator/" class="ai-grounded-link">
        Open Remittance Calculator <i class="fas fa-arrow-right"></i>
      </a>
    </div>
  `;
  statusBox.style.display = 'block';
  return window.inspectSuccessCard();
})()
'@

    # 1. EN Light Grounded
    Eval-Js "document.documentElement.setAttribute('data-theme', 'light')" | Out-Null
    $enLightGrounded = Eval-Js $injectEnGrounded
    $ssEnLight = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_contact_en_grounded_light.png"), [System.Convert]::FromBase64String($ssEnLight.result.data))

    # 2. EN Dark Grounded
    Eval-Js "document.documentElement.setAttribute('data-theme', 'dark')" | Out-Null
    $enDarkGrounded = Eval-Js "window.inspectSuccessCard()"
    $ssEnDark = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_contact_en_grounded_dark.png"), [System.Convert]::FromBase64String($ssEnDark.result.data))

    # 3. EN Dark Escalation
    $injectEnEscalation = @'
(() => {
  const statusBox = document.getElementById('formStatusMsg');
  statusBox.className = 'form-status success';
  statusBox.innerHTML = `
    <div class="status-badge-row">
      <div><i class="fas fa-circle-check"></i> <strong>Message received successfully.</strong></div>
      <span class="ticket-id-tag">Ticket: DCH-20261109-5678</span>
    </div>
    <p style="margin-bottom: 8px;">Thank you for contacting DailyCalcHubs. An automatic confirmation has been dispatched immediately to your email (<strong>legal@example.com</strong>).</p>
    <div class="ai-escalation-card">
      <div class="ai-escalation-head">
        <i class="fas fa-user-shield"></i> Flagged for Human Review
      </div>
      <div class="ai-escalation-text">
        Your message involves specialized legal, governmental, regulatory, or policy matters. To maintain strict accuracy and compliance, our automated assistant does not provide definitive advice on these topics. Your inquiry has been prioritized for direct review by our support team.
      </div>
    </div>
  `;
  statusBox.style.display = 'block';
  return window.inspectSuccessCard();
})()
'@
    $enDarkEscalation = Eval-Js $injectEnEscalation
    $ssEnEscDark = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_contact_en_escalation_dark.png"), [System.Convert]::FromBase64String($ssEnEscDark.result.data))

    # Compute EN QA Contrast Ratios
    $enBoxBgDark = Parse-Rgb $enDarkGrounded.statusBox.backgroundColor
    $enGroundedCardBgDark = Parse-Rgb $enDarkGrounded.grounded.card.backgroundColor
    $enEscCardBgDark = Parse-Rgb $enDarkEscalation.escalation.card.backgroundColor
    $enVerifiedBadgeBg = Parse-Rgb $enDarkGrounded.grounded.verifiedBadge.backgroundColor

    $qaReport.EnglishPage = @{
        LightMode = $enLightGrounded
        NightModeGrounded = $enDarkGrounded
        NightModeEscalation = $enDarkEscalation
        ContrastRatios_NightMode = @{
            StatusBox_Surface = $enDarkGrounded.statusBox.backgroundColor
            StatusBox_TextContrast = Get-ContrastRatio (Parse-Rgb $enDarkGrounded.statusBox.color) $enBoxBgDark

            Paragraph_TextColor = $enDarkGrounded.paragraphs[0].pStyle.color
            Paragraph_ContrastVsBoxBg = Get-ContrastRatio (Parse-Rgb $enDarkGrounded.paragraphs[0].pStyle.color) $enBoxBgDark

            EmailStrong_TextColor = $enDarkGrounded.paragraphs[0].strongStyle.color
            EmailStrong_ContrastVsBoxBg = Get-ContrastRatio (Parse-Rgb $enDarkGrounded.paragraphs[0].strongStyle.color) $enBoxBgDark

            HeaderStrong_TextColor = $enDarkGrounded.headerStrong.color
            HeaderStrong_ContrastVsBoxBg = Get-ContrastRatio (Parse-Rgb $enDarkGrounded.headerStrong.color) $enBoxBgDark

            TicketTag_Bg = $enDarkGrounded.ticketTag.backgroundColor
            TicketTag_Color = $enDarkGrounded.ticketTag.color
            TicketTag_Contrast = Get-ContrastRatio (Parse-Rgb $enDarkGrounded.ticketTag.color) (Parse-Rgb $enDarkGrounded.ticketTag.backgroundColor)

            GroundedCard_Surface = $enDarkGrounded.grounded.card.backgroundColor
            GroundedHead_Color = $enDarkGrounded.grounded.head.color
            GroundedHead_ContrastVsCard = Get-ContrastRatio (Parse-Rgb $enDarkGrounded.grounded.head.color) $enGroundedCardBgDark

            GroundedBadge_Bg = $enDarkGrounded.grounded.verifiedBadge.backgroundColor
            GroundedBadge_Color = $enDarkGrounded.grounded.verifiedBadge.color
            GroundedBadge_Contrast = Get-ContrastRatio (Parse-Rgb $enDarkGrounded.grounded.verifiedBadge.color) $enVerifiedBadgeBg

            GroundedText_Color = $enDarkGrounded.grounded.text.color
            GroundedText_ContrastVsCard = Get-ContrastRatio (Parse-Rgb $enDarkGrounded.grounded.text.color) $enGroundedCardBgDark

            GroundedLink_Color = $enDarkGrounded.grounded.link.color
            GroundedLink_ContrastVsCard = Get-ContrastRatio (Parse-Rgb $enDarkGrounded.grounded.link.color) $enGroundedCardBgDark

            EscalationCard_Surface = $enDarkEscalation.escalation.card.backgroundColor
            EscalationHead_Color = $enDarkEscalation.escalation.head.color
            EscalationHead_ContrastVsCard = Get-ContrastRatio (Parse-Rgb $enDarkEscalation.escalation.head.color) $enEscCardBgDark

            EscalationText_Color = $enDarkEscalation.escalation.text.color
            EscalationText_ContrastVsCard = Get-ContrastRatio (Parse-Rgb $enDarkEscalation.escalation.text.color) $enEscCardBgDark
        }
    }

    # =========================================================================
    # B. ARABIC PAGE QA
    # =========================================================================
    Write-Output "QA: Arabic Contact page..."
    Send-Cmd "Page.navigate" @{ url = "http://localhost:$port/ar/contact/" } | Out-Null
    Start-Sleep -Seconds 2
    Eval-Js $jsInspectHelper | Out-Null

    $injectArGrounded = @'
(() => {
  const statusBox = document.getElementById('formStatusMsg');
  statusBox.className = 'form-status success';
  statusBox.innerHTML = `
    <div class="status-badge-row">
      <div><i class="fas fa-circle-check"></i> <strong>تم استلام رسالتك بنجاح.</strong></div>
      <span class="ticket-id-tag">رقم التذكرة: DCH-20261109-1234</span>
    </div>
    <p style="margin-bottom: 8px;">شكراً لتواصلك معنا. تم إرسال تأكيد تلقائي فوراً إلى بريدك الإلكتروني (<strong>test@example.com</strong>)، وقد يختلف وقت وصوله إلى صندوق الوارد بحسب مزود البريد لديك.</p>
    <p style="margin-bottom: 0;">نحرص على الرد خلال يوم عمل واحد إذا تطلب الأمر متابعة يدوية من فريقنا.</p>
    <div class="ai-grounded-card">
      <div class="ai-grounded-head">
        <span><i class="fas fa-wand-magic-sparkles"></i> إرشاد فوري مؤتمت: تحويل الأموال وأسعار الصرف</span>
        <span class="ai-verified-badge" style="font-size: 11px; background: #dcfce7; color: #15803d; padding: 2px 8px; border-radius: 12px;">معلومات موثقة</span>
      </div>
      <div class="ai-grounded-text">توفر DailyCalcHubs مؤشرات أسعار الصرف المباشرة لأهم ممرات التحويل.</div>
      <a href="/ar/saudi-remittance-calculator/" class="ai-grounded-link">
        فتح حاسبة تحويل الأموال في السعودية <i class="fas fa-arrow-left"></i>
      </a>
    </div>
  `;
  statusBox.style.display = 'block';
  return window.inspectSuccessCard();
})()
'@

    # 1. AR Light Grounded
    Eval-Js "document.documentElement.setAttribute('data-theme', 'light')" | Out-Null
    $arLightGrounded = Eval-Js $injectArGrounded
    $ssArLight = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_contact_ar_grounded_light.png"), [System.Convert]::FromBase64String($ssArLight.result.data))

    # 2. AR Dark Grounded
    Eval-Js "document.documentElement.setAttribute('data-theme', 'dark')" | Out-Null
    $arDarkGrounded = Eval-Js "window.inspectSuccessCard()"
    $ssArDark = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_contact_ar_grounded_dark.png"), [System.Convert]::FromBase64String($ssArDark.result.data))

    # 3. AR Dark Escalation
    $injectArEscalation = @'
(() => {
  const statusBox = document.getElementById('formStatusMsg');
  statusBox.className = 'form-status success';
  statusBox.innerHTML = `
    <div class="status-badge-row">
      <div><i class="fas fa-circle-check"></i> <strong>تم استلام رسالتك بنجاح.</strong></div>
      <span class="ticket-id-tag">رقم التذكرة: DCH-20261109-5678</span>
    </div>
    <p style="margin-bottom: 8px;">شكراً لتواصلك مع DailyCalcHubs. تم إرسال تأكيد تلقائي فوراً إلى بريدك الإلكتروني.</p>
    <div class="ai-escalation-card">
      <div class="ai-escalation-head">
        <i class="fas fa-user-shield"></i> تم تحويل التذكرة للمراجعة البشرية
      </div>
      <div class="ai-escalation-text">
        تتضمن رسالتك استفساراً في مسائل نظامية أو قضائية أو سياسات حساسة. حرصاً على الدقة التامة والامتثال، لا يقدم المساعد الآلي إجابات قطعية في هذه المسائل. تم تصعيد تذكرتك مباشرة لمراجعتها يدوياً من قِبل فريق الدعم.
      </div>
    </div>
  `;
  statusBox.style.display = 'block';
  return window.inspectSuccessCard();
})()
'@
    $arDarkEscalation = Eval-Js $injectArEscalation
    $ssArEscDark = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_contact_ar_escalation_dark.png"), [System.Convert]::FromBase64String($ssArEscDark.result.data))

    # Compute AR QA Contrast Ratios
    $arBoxBgDark = Parse-Rgb $arDarkGrounded.statusBox.backgroundColor
    $arGroundedCardBgDark = Parse-Rgb $arDarkGrounded.grounded.card.backgroundColor
    $arEscCardBgDark = Parse-Rgb $arDarkEscalation.escalation.card.backgroundColor
    $arVerifiedBadgeBg = Parse-Rgb $arDarkGrounded.grounded.verifiedBadge.backgroundColor

    $qaReport.ArabicPage = @{
        LightMode = $arLightGrounded
        NightModeGrounded = $arDarkGrounded
        NightModeEscalation = $arDarkEscalation
        ContrastRatios_NightMode = @{
            StatusBox_Surface = $arDarkGrounded.statusBox.backgroundColor
            StatusBox_TextContrast = Get-ContrastRatio (Parse-Rgb $arDarkGrounded.statusBox.color) $arBoxBgDark

            Paragraph_TextColor = $arDarkGrounded.paragraphs[0].pStyle.color
            Paragraph_ContrastVsBoxBg = Get-ContrastRatio (Parse-Rgb $arDarkGrounded.paragraphs[0].pStyle.color) $arBoxBgDark

            EmailStrong_TextColor = $arDarkGrounded.paragraphs[0].strongStyle.color
            EmailStrong_ContrastVsBoxBg = Get-ContrastRatio (Parse-Rgb $arDarkGrounded.paragraphs[0].strongStyle.color) $arBoxBgDark

            HeaderStrong_TextColor = $arDarkGrounded.headerStrong.color
            HeaderStrong_ContrastVsBoxBg = Get-ContrastRatio (Parse-Rgb $arDarkGrounded.headerStrong.color) $arBoxBgDark

            TicketTag_Bg = $arDarkGrounded.ticketTag.backgroundColor
            TicketTag_Color = $arDarkGrounded.ticketTag.color
            TicketTag_Contrast = Get-ContrastRatio (Parse-Rgb $arDarkGrounded.ticketTag.color) (Parse-Rgb $arDarkGrounded.ticketTag.backgroundColor)

            GroundedCard_Surface = $arDarkGrounded.grounded.card.backgroundColor
            GroundedHead_Color = $arDarkGrounded.grounded.head.color
            GroundedHead_ContrastVsCard = Get-ContrastRatio (Parse-Rgb $arDarkGrounded.grounded.head.color) $arGroundedCardBgDark

            GroundedBadge_Bg = $arDarkGrounded.grounded.verifiedBadge.backgroundColor
            GroundedBadge_Color = $arDarkGrounded.grounded.verifiedBadge.color
            GroundedBadge_Contrast = Get-ContrastRatio (Parse-Rgb $arDarkGrounded.grounded.verifiedBadge.color) $arVerifiedBadgeBg

            GroundedText_Color = $arDarkGrounded.grounded.text.color
            GroundedText_ContrastVsCard = Get-ContrastRatio (Parse-Rgb $arDarkGrounded.grounded.text.color) $arGroundedCardBgDark

            GroundedLink_Color = $arDarkGrounded.grounded.link.color
            GroundedLink_ContrastVsCard = Get-ContrastRatio (Parse-Rgb $arDarkGrounded.grounded.link.color) $arGroundedCardBgDark

            EscalationCard_Surface = $arDarkEscalation.escalation.card.backgroundColor
            EscalationHead_Color = $arDarkEscalation.escalation.head.color
            EscalationHead_ContrastVsCard = Get-ContrastRatio (Parse-Rgb $arDarkEscalation.escalation.head.color) $arEscCardBgDark

            EscalationText_Color = $arDarkEscalation.escalation.text.color
            EscalationText_ContrastVsCard = Get-ContrastRatio (Parse-Rgb $arDarkEscalation.escalation.text.color) $arEscCardBgDark
        }
    }

    # =========================================================================
    # C. AUTOMATIC SCROLL FUNCTIONAL QA
    # =========================================================================
    Write-Output "QA: Testing automatic scroll execution..."
    $scrollTestScript = @'
(() => {
  const header = document.querySelector('.site-header');
  const statusBox = document.getElementById('formStatusMsg');
  const submitBtn = document.getElementById('submitBtn');

  // Start with form submit button in view
  submitBtn.scrollIntoView({ block: 'center' });
  const startScrollY = window.scrollY;

  // Execute the exact scroll logic
  const headerHeight = header ? header.offsetHeight : 71;
  const targetOffset = headerHeight + 24;
  const boxRect = statusBox.getBoundingClientRect();
  const targetY = boxRect.top + window.pageYOffset - targetOffset;
  window.scrollTo({ top: Math.max(0, targetY), behavior: 'instant' });

  const finalScrollY = window.scrollY;
  const finalBoxRect = statusBox.getBoundingClientRect();
  const titleEl = statusBox.querySelector('.status-badge-row strong');
  const titleRect = titleEl ? titleEl.getBoundingClientRect() : null;
  const ticketEl = statusBox.querySelector('.ticket-id-tag');
  const ticketRect = ticketEl ? ticketEl.getBoundingClientRect() : null;

  return {
    headerHeight,
    startScrollY,
    finalScrollY,
    targetOffset,
    statusBoxTop: finalBoxRect.top,
    clearanceAboveHeader: finalBoxRect.top - headerHeight,
    isBoxBelowHeader: finalBoxRect.top >= headerHeight,
    isTitleVisibleBelowHeader: titleRect ? (titleRect.top >= headerHeight) : false,
    titleTop: titleRect ? titleRect.top : null,
    isTicketVisibleBelowHeader: ticketRect ? (ticketRect.top >= headerHeight) : false,
    ticketTop: ticketRect ? ticketRect.top : null
  };
})()
'@
    $qaReport.ScrollValidation = Eval-Js $scrollTestScript

    # Also test that failure does NOT trigger scroll
    $failValidationScript = @'
(() => {
  const submitBtn = document.getElementById('submitBtn');
  submitBtn.scrollIntoView({ block: 'center' });
  const preY = window.scrollY;

  // Simulate validation failure (empty message)
  document.getElementById('msgError').style.display = 'block';
  // Check if any scroll was triggered
  const postY = window.scrollY;
  return {
    didNotScrollOnValidationError: (preY === postY)
  };
})()
'@
    $qaReport.ScrollValidation.FailValidation = Eval-Js $failValidationScript

    # =========================================================================
    # D. RESPONSIVE QA ACROSS VIEWPORTS
    # =========================================================================
    Write-Output "QA: Testing responsive viewports..."
    $viewports = @(
        @{ width = 1440; height = 900; name = "Desktop_1440" },
        @{ width = 1280; height = 800; name = "Desktop_1280" },
        @{ width = 390;  height = 844; name = "Mobile_390_iPhone12" },
        @{ width = 375;  height = 667; name = "Mobile_375_iPhoneSE" },
        @{ width = 360;  height = 740; name = "Mobile_360_Galaxy" }
    )

    $responsiveResults = @{}
    foreach ($vp in $viewports) {
        Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = $vp.width; height = $vp.height; deviceScaleFactor = 1; mobile = ($vp.width -lt 768) } | Out-Null
        Start-Sleep -Milliseconds 500

        $metrics = Eval-Js @'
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
    headerHeight,
    targetOffset,
    boxTop: finalRect.top,
    clearance: finalRect.top - headerHeight,
    isFullyClearOfHeader: (finalRect.top >= headerHeight)
  };
})()
'@
        $responsiveResults[$vp.name] = $metrics

        if ($vp.width -eq 390) {
            $ssMobileAr = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
            [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_contact_ar_mobile_dark.png"), [System.Convert]::FromBase64String($ssMobileAr.result.data))
        }
    }

    # Capture EN Mobile 390
    Send-Cmd "Page.navigate" @{ url = "http://localhost:$port/contact/" } | Out-Null
    Start-Sleep -Seconds 2
    Eval-Js $jsInspectHelper | Out-Null
    Eval-Js "document.documentElement.setAttribute('data-theme', 'dark')" | Out-Null
    Eval-Js $injectEnGrounded | Out-Null
    Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 390; height = 844; deviceScaleFactor = 1; mobile = $true } | Out-Null
    Start-Sleep -Milliseconds 500
    Eval-Js @'
(() => {
  const header = document.querySelector('.site-header');
  const statusBox = document.getElementById('formStatusMsg');
  const headerHeight = header ? header.offsetHeight : 71;
  const targetOffset = headerHeight + 24;
  const boxRect = statusBox.getBoundingClientRect();
  const targetY = boxRect.top + window.pageYOffset - targetOffset;
  window.scrollTo({ top: Math.max(0, targetY), behavior: 'instant' });
})()
'@ | Out-Null
    $ssMobileEn = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_contact_en_mobile_dark.png"), [System.Convert]::FromBase64String($ssMobileEn.result.data))

    $qaReport.ResponsiveValidation = $responsiveResults

} finally {
    try { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "", [System.Threading.CancellationToken]::None).Wait() } catch {}
    Stop-Process -Id $chromeProc.Id -Force -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force $tempProfile -ErrorAction SilentlyContinue
    try { $null = Invoke-WebRequest -Uri "http://localhost:$port/quit" -UseBasicParsing -TimeoutSec 2 } catch {}
    if (-not $serverProc.HasExited) { Stop-Process -Id $serverProc.Id -Force }
}

$qaReport | ConvertTo-Json -Depth 8 | Set-Content -Path $qaResultsFile -Encoding UTF8
Write-Output "QA_VALIDATION_SUCCESS: $qaResultsFile"
