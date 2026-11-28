param(
    [int]$CdpPort = 9984
)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
$resultsFile = Join-Path $artifactDir "contact_success_card_audit_results.json"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_audit_sc_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$chromeProcess = Start-Process -FilePath $chromePath -ArgumentList @(
    "--remote-debugging-port=$CdpPort",
    "--user-data-dir=$tempProfile",
    "--no-first-run",
    "--no-default-browser-check",
    "--disable-background-networking",
    "--headless=new"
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

$auditData = @{
    EnglishPage = @{
        LightMode = @{}
        NightMode = @{}
        ContrastMatrix = @{}
        LayoutAndScroll = @{}
    }
    ArabicPage = @{
        LightMode = @{}
        NightMode = @{}
        ContrastMatrix = @{}
        LayoutAndScroll = @{}
    }
}

try {
    $targetsJson = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json"
    $pageTarget = $targetsJson | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    $wsUri = [System.Uri]::new($pageTarget.webSocketDebuggerUrl)

    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync($wsUri, [System.Threading.CancellationToken]::None).Wait()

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

    $themeCss = [System.IO.File]::ReadAllText((Resolve-Path "theme.css").Path)

    # =========================================================================
    # AUDIT ENGLISH PAGE
    # =========================================================================
    $enPath = ("file:///" + (Resolve-Path "contact/index.html").Path.Replace("\", "/"))
    Send-Cmd "Page.navigate" @{ url = $enPath } | Out-Null
    Start-Sleep -Seconds 2

    # Inject theme.css
    Eval-Js @"
(() => {
  const s = document.createElement('style');
  s.id = 'audit-theme-css';
  s.textContent = $($themeCss | ConvertTo-Json);
  document.head.appendChild(s);
})()
"@ | Out-Null

    # Inspection script template
    $inspectScriptTemplate = @"
(() => {
  const statusBox = document.getElementById('formStatusMsg');
  const cardGrounded = statusBox.querySelector('.ai-grounded-card');
  const cardEscalation = statusBox.querySelector('.ai-escalation-card');

  function getElStyle(el) {
    if (!el) return null;
    const cs = window.getComputedStyle(el);
    return {
      tagName: el.tagName,
      className: el.className,
      color: cs.color,
      backgroundColor: cs.backgroundColor,
      borderColor: cs.borderColor,
      fontSize: cs.fontSize,
      fontWeight: cs.fontWeight
    };
  }

  // Find elements
  const mainBox = statusBox;
  const headerDiv = statusBox.querySelector('.status-badge-row > div');
  const headerStrong = statusBox.querySelector('.status-badge-row strong');
  const ticketBadge = statusBox.querySelector('.ticket-id-tag');
  const paragraphs = Array.from(statusBox.querySelectorAll('p')).map(p => ({
    text: p.textContent.slice(0, 40) + '...',
    style: getElStyle(p),
    strongStyle: getElStyle(p.querySelector('strong'))
  }));

  const groundedData = cardGrounded ? {
    card: getElStyle(cardGrounded),
    head: getElStyle(cardGrounded.querySelector('.ai-grounded-head')),
    headSpanTitle: getElStyle(cardGrounded.querySelector('.ai-grounded-head > span:first-child')),
    verifiedBadge: getElStyle(cardGrounded.querySelector('.ai-grounded-head > span:last-child')),
    text: getElStyle(cardGrounded.querySelector('.ai-grounded-text')),
    link: getElStyle(cardGrounded.querySelector('.ai-grounded-link'))
  } : null;

  const escalationData = cardEscalation ? {
    card: getElStyle(cardEscalation),
    head: getElStyle(cardEscalation.querySelector('.ai-escalation-head')),
    text: getElStyle(cardEscalation.querySelector('.ai-escalation-text'))
  } : null;

  return {
    mainBox: getElStyle(mainBox),
    headerDiv: getElStyle(headerDiv),
    headerStrong: getElStyle(headerStrong),
    ticketBadge: getElStyle(ticketBadge),
    paragraphs,
    grounded: groundedData,
    escalation: escalationData
  };
})()
"@

    # Inject Grounded Success Card into English page
    $injectEnGrounded = @"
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
        <span style="font-size: 11px; background: #dcfce7; color: #15803d; padding: 2px 8px; border-radius: 12px;">Verified Knowledge</span>
      </div>
      <div class="ai-grounded-text">DailyCalcHubs provides live currency indicators for major remittance corridors.</div>
      <a href="/saudi-remittance-calculator/" class="ai-grounded-link">
        Open Remittance Calculator <i class="fas fa-arrow-right"></i>
      </a>
    </div>
  `;
  statusBox.style.display = 'block';
})()
"@
    Eval-Js $injectEnGrounded | Out-Null

    # Light Mode Measurements (EN)
    Eval-Js "document.documentElement.setAttribute('data-theme', 'light')" | Out-Null
    $auditData.EnglishPage.LightMode = Eval-Js $inspectScriptTemplate

    # Capture Screenshot EN Light Mode
    $ssEnLight = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "audit_contact_en_success_light.png"), [System.Convert]::FromBase64String($ssEnLight.result.data))

    # Night Mode Measurements (EN)
    Eval-Js "document.documentElement.setAttribute('data-theme', 'dark')" | Out-Null
    $auditData.EnglishPage.NightMode = Eval-Js $inspectScriptTemplate

    # Capture Screenshot EN Night Mode
    $ssEnDark = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "audit_contact_en_success_dark.png"), [System.Convert]::FromBase64String($ssEnDark.result.data))

    # Calculate EN Night Mode Contrast Ratios
    $nm = $auditData.EnglishPage.NightMode
    $boxBg = Parse-Rgb $nm.mainBox.backgroundColor
    $auditData.EnglishPage.ContrastMatrix = @{
        MainBox_ColorVsBg = @{
            Fg = $nm.mainBox.color
            Bg = $nm.mainBox.backgroundColor
            Ratio = Get-ContrastRatio (Parse-Rgb $nm.mainBox.color) $boxBg
            WcagAA = (Get-ContrastRatio (Parse-Rgb $nm.mainBox.color) $boxBg) -ge 4.5
        }
        Paragraph_ColorVsBoxBg = @{
            Fg = $nm.paragraphs[0].style.color
            Bg = $nm.mainBox.backgroundColor
            Ratio = Get-ContrastRatio (Parse-Rgb $nm.paragraphs[0].style.color) $boxBg
            WcagAA = (Get-ContrastRatio (Parse-Rgb $nm.paragraphs[0].style.color) $boxBg) -ge 4.5
        }
        EmailStrong_ColorVsBoxBg = @{
            Fg = $nm.paragraphs[0].strongStyle.color
            Bg = $nm.mainBox.backgroundColor
            Ratio = Get-ContrastRatio (Parse-Rgb $nm.paragraphs[0].strongStyle.color) $boxBg
            WcagAA = (Get-ContrastRatio (Parse-Rgb $nm.paragraphs[0].strongStyle.color) $boxBg) -ge 4.5
        }
        HeaderStrong_ColorVsBoxBg = @{
            Fg = $nm.headerStrong.color
            Bg = $nm.mainBox.backgroundColor
            Ratio = Get-ContrastRatio (Parse-Rgb $nm.headerStrong.color) $boxBg
            WcagAA = (Get-ContrastRatio (Parse-Rgb $nm.headerStrong.color) $boxBg) -ge 4.5
        }
        GroundedCard_HeadColorVsCardBg = @{
            Fg = $nm.grounded.head.color
            Bg = $nm.grounded.card.backgroundColor
            Ratio = Get-ContrastRatio (Parse-Rgb $nm.grounded.head.color) (Parse-Rgb $nm.grounded.card.backgroundColor)
            WcagAA = (Get-ContrastRatio (Parse-Rgb $nm.grounded.head.color) (Parse-Rgb $nm.grounded.card.backgroundColor)) -ge 4.5
        }
        GroundedCard_TextColorVsCardBg = @{
            Fg = $nm.grounded.text.color
            Bg = $nm.grounded.card.backgroundColor
            Ratio = Get-ContrastRatio (Parse-Rgb $nm.grounded.text.color) (Parse-Rgb $nm.grounded.card.backgroundColor)
            WcagAA = (Get-ContrastRatio (Parse-Rgb $nm.grounded.text.color) (Parse-Rgb $nm.grounded.card.backgroundColor)) -ge 4.5
        }
        GroundedCard_BadgeFgVsBadgeBg = @{
            Fg = $nm.grounded.verifiedBadge.color
            Bg = $nm.grounded.verifiedBadge.backgroundColor
            Ratio = Get-ContrastRatio (Parse-Rgb $nm.grounded.verifiedBadge.color) (Parse-Rgb $nm.grounded.verifiedBadge.backgroundColor)
            WcagAA = (Get-ContrastRatio (Parse-Rgb $nm.grounded.verifiedBadge.color) (Parse-Rgb $nm.grounded.verifiedBadge.backgroundColor)) -ge 4.5
        }
        GroundedCard_LinkVsCardBg = @{
            Fg = $nm.grounded.link.color
            Bg = $nm.grounded.card.backgroundColor
            Ratio = Get-ContrastRatio (Parse-Rgb $nm.grounded.link.color) (Parse-Rgb $nm.grounded.card.backgroundColor)
            WcagAA = (Get-ContrastRatio (Parse-Rgb $nm.grounded.link.color) (Parse-Rgb $nm.grounded.card.backgroundColor)) -ge 4.5
        }
        TicketBadge_FgVsBg = @{
            Fg = $nm.ticketBadge.color
            Bg = $nm.ticketBadge.backgroundColor
            Ratio = Get-ContrastRatio (Parse-Rgb $nm.ticketBadge.color) (Parse-Rgb $nm.ticketBadge.backgroundColor)
            WcagAA = (Get-ContrastRatio (Parse-Rgb $nm.ticketBadge.color) (Parse-Rgb $nm.ticketBadge.backgroundColor)) -ge 4.5
        }
    }

    # Layout & Scroll geometry check on EN
    $layoutScript = @"
(() => {
  const header = document.querySelector('.site-header');
  const headerRect = header ? header.getBoundingClientRect() : null;
  const statusBox = document.getElementById('formStatusMsg');
  const boxRect = statusBox.getBoundingClientRect();
  const submitBtn = document.getElementById('submitBtn');
  const btnRect = submitBtn.getBoundingClientRect();

  return {
    windowScrollY: window.scrollY,
    windowInnerHeight: window.innerHeight,
    headerHeight: header ? header.offsetHeight : 0,
    headerBottom: headerRect ? headerRect.bottom : 0,
    boxTop: boxRect.top,
    boxBottom: boxRect.bottom,
    boxHeight: boxRect.height,
    isBoxFullyVisible: (boxRect.top >= (header ? header.offsetHeight : 0)) && (boxRect.bottom <= window.innerHeight),
    isBoxCutOffBottom: boxRect.bottom > window.innerHeight
  };
})()
"@
    $auditData.EnglishPage.LayoutAndScroll = Eval-Js $layoutScript

    # Also test Escalation Card on EN
    $injectEnEscalation = @"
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
})()
"@
    Eval-Js $injectEnEscalation | Out-Null
    $escData = Eval-Js $inspectScriptTemplate
    $auditData.EnglishPage.ContrastMatrix.EscalationCard_HeadColorVsCardBg = @{
        Fg = $escData.escalation.head.color
        Bg = $escData.escalation.card.backgroundColor
        Ratio = Get-ContrastRatio (Parse-Rgb $escData.escalation.head.color) (Parse-Rgb $escData.escalation.card.backgroundColor)
        WcagAA = (Get-ContrastRatio (Parse-Rgb $escData.escalation.head.color) (Parse-Rgb $escData.escalation.card.backgroundColor)) -ge 4.5
    }
    $auditData.EnglishPage.ContrastMatrix.EscalationCard_TextColorVsCardBg = @{
        Fg = $escData.escalation.text.color
        Bg = $escData.escalation.card.backgroundColor
        Ratio = Get-ContrastRatio (Parse-Rgb $escData.escalation.text.color) (Parse-Rgb $escData.escalation.card.backgroundColor)
        WcagAA = (Get-ContrastRatio (Parse-Rgb $escData.escalation.text.color) (Parse-Rgb $escData.escalation.card.backgroundColor)) -ge 4.5
    }

    $ssEnEsc = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "audit_contact_en_escalation_dark.png"), [System.Convert]::FromBase64String($ssEnEsc.result.data))

    # =========================================================================
    # AUDIT ARABIC PAGE
    # =========================================================================
    $arPath = ("file:///" + (Resolve-Path "ar/contact/index.html").Path.Replace("\", "/"))
    Send-Cmd "Page.navigate" @{ url = $arPath } | Out-Null
    Start-Sleep -Seconds 2

    # Inject theme.css
    Eval-Js @"
(() => {
  const s = document.createElement('style');
  s.id = 'audit-theme-css';
  s.textContent = $($themeCss | ConvertTo-Json);
  document.head.appendChild(s);
})()
"@ | Out-Null

    # Inject Grounded Success Card into Arabic page
    $injectArGrounded = @"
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
        <span style="font-size: 11px; background: #dcfce7; color: #15803d; padding: 2px 8px; border-radius: 12px;">معلومات موثقة</span>
      </div>
      <div class="ai-grounded-text">توفر DailyCalcHubs مؤشرات أسعار الصرف المباشرة لأهم ممرات التحويل.</div>
      <a href="/ar/saudi-remittance-calculator/" class="ai-grounded-link">
        فتح حاسبة تحويل الأموال في السعودية <i class="fas fa-arrow-left"></i>
      </a>
    </div>
  `;
  statusBox.style.display = 'block';
})()
"@
    Eval-Js $injectArGrounded | Out-Null

    # Light Mode Measurements (AR)
    Eval-Js "document.documentElement.setAttribute('data-theme', 'light')" | Out-Null
    $auditData.ArabicPage.LightMode = Eval-Js $inspectScriptTemplate

    # Capture Screenshot AR Light Mode
    $ssArLight = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "audit_contact_ar_success_light.png"), [System.Convert]::FromBase64String($ssArLight.result.data))

    # Night Mode Measurements (AR)
    Eval-Js "document.documentElement.setAttribute('data-theme', 'dark')" | Out-Null
    $auditData.ArabicPage.NightMode = Eval-Js $inspectScriptTemplate

    # Capture Screenshot AR Night Mode
    $ssArDark = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "audit_contact_ar_success_dark.png"), [System.Convert]::FromBase64String($ssArDark.result.data))

    # Calculate AR Night Mode Contrast Ratios
    $nmAr = $auditData.ArabicPage.NightMode
    $boxBgAr = Parse-Rgb $nmAr.mainBox.backgroundColor
    $auditData.ArabicPage.ContrastMatrix = @{
        MainBox_ColorVsBg = @{
            Fg = $nmAr.mainBox.color
            Bg = $nmAr.mainBox.backgroundColor
            Ratio = Get-ContrastRatio (Parse-Rgb $nmAr.mainBox.color) $boxBgAr
            WcagAA = (Get-ContrastRatio (Parse-Rgb $nmAr.mainBox.color) $boxBgAr) -ge 4.5
        }
        Paragraph_ColorVsBoxBg = @{
            Fg = $nmAr.paragraphs[0].style.color
            Bg = $nmAr.mainBox.backgroundColor
            Ratio = Get-ContrastRatio (Parse-Rgb $nmAr.paragraphs[0].style.color) $boxBgAr
            WcagAA = (Get-ContrastRatio (Parse-Rgb $nmAr.paragraphs[0].style.color) $boxBgAr) -ge 4.5
        }
        EmailStrong_ColorVsBoxBg = @{
            Fg = $nmAr.paragraphs[0].strongStyle.color
            Bg = $nmAr.mainBox.backgroundColor
            Ratio = Get-ContrastRatio (Parse-Rgb $nmAr.paragraphs[0].strongStyle.color) $boxBgAr
            WcagAA = (Get-ContrastRatio (Parse-Rgb $nmAr.paragraphs[0].strongStyle.color) $boxBgAr) -ge 4.5
        }
        HeaderStrong_ColorVsBoxBg = @{
            Fg = $nmAr.headerStrong.color
            Bg = $nmAr.mainBox.backgroundColor
            Ratio = Get-ContrastRatio (Parse-Rgb $nmAr.headerStrong.color) $boxBgAr
            WcagAA = (Get-ContrastRatio (Parse-Rgb $nmAr.headerStrong.color) $boxBgAr) -ge 4.5
        }
        GroundedCard_HeadColorVsCardBg = @{
            Fg = $nmAr.grounded.head.color
            Bg = $nmAr.grounded.card.backgroundColor
            Ratio = Get-ContrastRatio (Parse-Rgb $nmAr.grounded.head.color) (Parse-Rgb $nmAr.grounded.card.backgroundColor)
            WcagAA = (Get-ContrastRatio (Parse-Rgb $nmAr.grounded.head.color) (Parse-Rgb $nmAr.grounded.card.backgroundColor)) -ge 4.5
        }
        GroundedCard_TextColorVsCardBg = @{
            Fg = $nmAr.grounded.text.color
            Bg = $nmAr.grounded.card.backgroundColor
            Ratio = Get-ContrastRatio (Parse-Rgb $nmAr.grounded.text.color) (Parse-Rgb $nmAr.grounded.card.backgroundColor)
            WcagAA = (Get-ContrastRatio (Parse-Rgb $nmAr.grounded.text.color) (Parse-Rgb $nmAr.grounded.card.backgroundColor)) -ge 4.5
        }
        GroundedCard_BadgeFgVsBadgeBg = @{
            Fg = $nmAr.grounded.verifiedBadge.color
            Bg = $nmAr.grounded.verifiedBadge.backgroundColor
            Ratio = Get-ContrastRatio (Parse-Rgb $nmAr.grounded.verifiedBadge.color) (Parse-Rgb $nmAr.grounded.verifiedBadge.backgroundColor)
            WcagAA = (Get-ContrastRatio (Parse-Rgb $nmAr.grounded.verifiedBadge.color) (Parse-Rgb $nmAr.grounded.verifiedBadge.backgroundColor)) -ge 4.5
        }
        GroundedCard_LinkVsCardBg = @{
            Fg = $nmAr.grounded.link.color
            Bg = $nmAr.grounded.card.backgroundColor
            Ratio = Get-ContrastRatio (Parse-Rgb $nmAr.grounded.link.color) (Parse-Rgb $nmAr.grounded.card.backgroundColor)
            WcagAA = (Get-ContrastRatio (Parse-Rgb $nmAr.grounded.link.color) (Parse-Rgb $nmAr.grounded.card.backgroundColor)) -ge 4.5
        }
        TicketBadge_FgVsBg = @{
            Fg = $nmAr.ticketBadge.color
            Bg = $nmAr.ticketBadge.backgroundColor
            Ratio = Get-ContrastRatio (Parse-Rgb $nmAr.ticketBadge.color) (Parse-Rgb $nmAr.ticketBadge.backgroundColor)
            WcagAA = (Get-ContrastRatio (Parse-Rgb $nmAr.ticketBadge.color) (Parse-Rgb $nmAr.ticketBadge.backgroundColor)) -ge 4.5
        }
    }

    # Layout & Scroll geometry check on AR
    $auditData.ArabicPage.LayoutAndScroll = Eval-Js $layoutScript

    # Also test Escalation Card on AR
    $injectArEscalation = @"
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
})()
"@
    Eval-Js $injectArEscalation | Out-Null
    $escDataAr = Eval-Js $inspectScriptTemplate
    $auditData.ArabicPage.ContrastMatrix.EscalationCard_HeadColorVsCardBg = @{
        Fg = $escDataAr.escalation.head.color
        Bg = $escDataAr.escalation.card.backgroundColor
        Ratio = Get-ContrastRatio (Parse-Rgb $escDataAr.escalation.head.color) (Parse-Rgb $escDataAr.escalation.card.backgroundColor)
        WcagAA = (Get-ContrastRatio (Parse-Rgb $escDataAr.escalation.head.color) (Parse-Rgb $escDataAr.escalation.card.backgroundColor)) -ge 4.5
    }
    $auditData.ArabicPage.ContrastMatrix.EscalationCard_TextColorVsCardBg = @{
        Fg = $escDataAr.escalation.text.color
        Bg = $escDataAr.escalation.card.backgroundColor
        Ratio = Get-ContrastRatio (Parse-Rgb $escDataAr.escalation.text.color) (Parse-Rgb $escDataAr.escalation.card.backgroundColor)
        WcagAA = (Get-ContrastRatio (Parse-Rgb $escDataAr.escalation.text.color) (Parse-Rgb $escDataAr.escalation.card.backgroundColor)) -ge 4.5
    }

    $ssArEsc = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "audit_contact_ar_escalation_dark.png"), [System.Convert]::FromBase64String($ssArEsc.result.data))

    try { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "", [System.Threading.CancellationToken]::None).Wait() } catch {}

} finally {
    Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force $tempProfile -ErrorAction SilentlyContinue
}

$auditData | ConvertTo-Json -Depth 6 | Set-Content -Path $resultsFile -Encoding UTF8
Write-Output "Audit script completed. Results saved to $resultsFile"
