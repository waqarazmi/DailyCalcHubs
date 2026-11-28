param(
    [int]$HttpPort = 8089,
    [int]$CdpPort = 9985
)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
$resultsFile = Join-Path $artifactDir "contact_success_card_audit_results.json"
$root = (Get-Location).Path

# Cleanup any existing chrome on this port
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}
Get-Job | Stop-Job -ErrorAction SilentlyContinue | Remove-Job -ErrorAction SilentlyContinue

# 1. Start Local HTTP Server
$serverScript = {
    param($port, $root)
    $listener = [System.Net.HttpListener]::new()
    $listener.Prefixes.Add("http://localhost:$port/")
    $listener.Start()
    while ($listener.IsListening) {
        $context = $listener.GetContext()
        $req = $context.Request
        $res = $context.Response

        $urlPath = $req.Url.AbsolutePath
        if ($urlPath.EndsWith("/")) {
            $filePath = Join-Path $root ($urlPath.TrimStart('/') + "index.html")
        } else {
            $filePath = Join-Path $root $urlPath.TrimStart('/')
            if (-not (Test-Path $filePath) -and (Test-Path (Join-Path $filePath "index.html"))) {
                $filePath = Join-Path $filePath "index.html"
            }
        }

        if (Test-Path $filePath -PathType Leaf) {
            $bytes = [System.IO.File]::ReadAllBytes($filePath)
            if ($filePath.EndsWith(".html")) { $res.ContentType = "text/html; charset=utf-8" }
            elseif ($filePath.EndsWith(".css")) { $res.ContentType = "text/css; charset=utf-8" }
            elseif ($filePath.EndsWith(".js")) { $res.ContentType = "application/javascript; charset=utf-8" }
            $res.ContentLength64 = $bytes.Length
            $res.OutputStream.Write($bytes, 0, $bytes.Length)
        } else {
            $res.StatusCode = 404
            $b = [System.Text.Encoding]::UTF8.GetBytes("Not Found")
            $res.OutputStream.Write($b, 0, $b.Length)
        }
        $res.OutputStream.Close()
    }
}
$httpJob = Start-Job -ScriptBlock $serverScript -ArgumentList @($HttpPort, $root)
Start-Sleep -Seconds 1

# 2. Start Chrome
$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_audit_live_" + [System.Guid]::NewGuid().ToString("N"))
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

$auditReport = @{
    EnglishPage = @{}
    ArabicPage = @{}
    ScrollInvestigation = @{}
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

    # Inspection JS helper function
    $jsInspectHelper = @'
function inspectSuccessCard() {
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
    textSnippet: p.textContent.trim().slice(0, 50),
    pStyle: getInfo(p),
    strongStyle: getInfo(p.querySelector('strong'))
  }));

  const grounded = cardGrounded ? {
    card: getInfo(cardGrounded),
    head: getInfo(cardGrounded.querySelector('.ai-grounded-head')),
    headSpanTitle: getInfo(cardGrounded.querySelector('.ai-grounded-head span:first-child')),
    verifiedBadge: getInfo(cardGrounded.querySelector('.ai-grounded-head span:last-child')),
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
}
'@

    # =========================================================================
    # A. ENGLISH PAGE INSPECTION
    # =========================================================================
    Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/contact/" } | Out-Null
    Start-Sleep -Seconds 2

    # Inject helper and Grounded Guidance Success Card
    $injectEnGrounded = @"
$jsInspectHelper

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
inspectSuccessCard();
"@

    # 1. EN Light Mode (Grounded)
    Eval-Js "document.documentElement.setAttribute('data-theme', 'light')" | Out-Null
    $enLightGrounded = Eval-Js $injectEnGrounded
    $ssEnLight = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "audit_en_grounded_light.png"), [System.Convert]::FromBase64String($ssEnLight.result.data))

    # 2. EN Night Mode (Grounded)
    Eval-Js "document.documentElement.setAttribute('data-theme', 'dark')" | Out-Null
    $enDarkGrounded = Eval-Js "inspectSuccessCard()"
    $ssEnDark = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "audit_en_grounded_dark.png"), [System.Convert]::FromBase64String($ssEnDark.result.data))

    # 3. EN Night Mode (Escalation)
    $injectEnEscalation = @"
$jsInspectHelper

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
inspectSuccessCard();
"@
    $enDarkEscalation = Eval-Js $injectEnEscalation
    $ssEnEscDark = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "audit_en_escalation_dark.png"), [System.Convert]::FromBase64String($ssEnEscDark.result.data))

    # Calculate EN Contrast Metrics
    $enBoxBgDark = Parse-Rgb $enDarkGrounded.statusBox.backgroundColor
    $enGroundedCardBgDark = Parse-Rgb $enDarkGrounded.grounded.card.backgroundColor
    $enEscCardBgDark = Parse-Rgb $enDarkEscalation.escalation.card.backgroundColor

    $auditReport.EnglishPage = @{
        LightMode = $enLightGrounded
        NightModeGrounded = $enDarkGrounded
        NightModeEscalation = $enDarkEscalation
        ContrastRatios_NightMode = @{
            StatusBox_Surface = $enDarkGrounded.statusBox.backgroundColor
            StatusBox_TextColor = $enDarkGrounded.statusBox.color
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

            GroundedText_Color = $enDarkGrounded.grounded.text.color
            GroundedText_ContrastVsCard = Get-ContrastRatio (Parse-Rgb $enDarkGrounded.grounded.text.color) $enGroundedCardBgDark

            GroundedBadge_Bg = $enDarkGrounded.grounded.verifiedBadge.backgroundColor
            GroundedBadge_Color = $enDarkGrounded.grounded.verifiedBadge.color
            GroundedBadge_Contrast = Get-ContrastRatio (Parse-Rgb $enDarkGrounded.grounded.verifiedBadge.color) (Parse-Rgb $enDarkGrounded.grounded.verifiedBadge.backgroundColor)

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
    # B. ARABIC PAGE INSPECTION
    # =========================================================================
    Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/ar/contact/" } | Out-Null
    Start-Sleep -Seconds 2

    # Inject helper and Grounded Guidance Success Card on AR
    $injectArGrounded = @"
$jsInspectHelper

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
inspectSuccessCard();
"@

    # 1. AR Light Mode (Grounded)
    Eval-Js "document.documentElement.setAttribute('data-theme', 'light')" | Out-Null
    $arLightGrounded = Eval-Js $injectArGrounded
    $ssArLight = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "audit_ar_grounded_light.png"), [System.Convert]::FromBase64String($ssArLight.result.data))

    # 2. AR Night Mode (Grounded)
    Eval-Js "document.documentElement.setAttribute('data-theme', 'dark')" | Out-Null
    $arDarkGrounded = Eval-Js "inspectSuccessCard()"
    $ssArDark = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "audit_ar_grounded_dark.png"), [System.Convert]::FromBase64String($ssArDark.result.data))

    # 3. AR Night Mode (Escalation)
    $injectArEscalation = @"
$jsInspectHelper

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
inspectSuccessCard();
"@
    $arDarkEscalation = Eval-Js $injectArEscalation
    $ssArEscDark = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "audit_ar_escalation_dark.png"), [System.Convert]::FromBase64String($ssArEscDark.result.data))

    # Calculate AR Contrast Metrics
    $arBoxBgDark = Parse-Rgb $arDarkGrounded.statusBox.backgroundColor
    $arGroundedCardBgDark = Parse-Rgb $arDarkGrounded.grounded.card.backgroundColor
    $arEscCardBgDark = Parse-Rgb $arDarkEscalation.escalation.card.backgroundColor

    $auditReport.ArabicPage = @{
        LightMode = $arLightGrounded
        NightModeGrounded = $arDarkGrounded
        NightModeEscalation = $arDarkEscalation
        ContrastRatios_NightMode = @{
            StatusBox_Surface = $arDarkGrounded.statusBox.backgroundColor
            StatusBox_TextColor = $arDarkGrounded.statusBox.color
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

            GroundedText_Color = $arDarkGrounded.grounded.text.color
            GroundedText_ContrastVsCard = Get-ContrastRatio (Parse-Rgb $arDarkGrounded.grounded.text.color) $arGroundedCardBgDark

            GroundedBadge_Bg = $arDarkGrounded.grounded.verifiedBadge.backgroundColor
            GroundedBadge_Color = $arDarkGrounded.grounded.verifiedBadge.color
            GroundedBadge_Contrast = Get-ContrastRatio (Parse-Rgb $arDarkGrounded.grounded.verifiedBadge.color) (Parse-Rgb $arDarkGrounded.grounded.verifiedBadge.backgroundColor)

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
    # C. ISSUE 2 — SCROLL & VIEWPORT GEOMETRY INVESTIGATION
    # =========================================================================
    $scrollEvalScript = @"
(() => {
  const header = document.querySelector('.site-header');
  const statusBox = document.getElementById('formStatusMsg');
  const submitBtn = document.getElementById('submitBtn');

  // Measure before any scroll
  const initialScrollY = window.scrollY;
  const headerHeight = header ? header.offsetHeight : 0;
  const viewportHeight = window.innerHeight;

  const boxRectBefore = statusBox.getBoundingClientRect();
  const btnRectBefore = submitBtn.getBoundingClientRect();

  // Test naive scrollIntoView()
  statusBox.scrollIntoView();
  const scrollYAfterNaive = window.scrollY;
  const boxRectAfterNaive = statusBox.getBoundingClientRect();
  const naiveTopHiddenByHeader = boxRectAfterNaive.top < headerHeight;
  const naiveObscuredPixels = Math.max(0, headerHeight - boxRectAfterNaive.top);

  // Test offset scroll: statusBox.getBoundingClientRect().top + window.pageYOffset - (headerHeight + 20)
  const targetOffsetTop = statusBox.getBoundingClientRect().top + window.pageYOffset - (headerHeight + 20);
  window.scrollTo({ top: targetOffsetTop, behavior: 'instant' });
  const scrollYAfterOffset = window.scrollY;
  const boxRectAfterOffset = statusBox.getBoundingClientRect();
  const offsetTopClearOfHeader = boxRectAfterOffset.top >= headerHeight;
  const offsetTopDistance = boxRectAfterOffset.top - headerHeight;

  // Restore initial scroll
  window.scrollTo(0, initialScrollY);

  return {
    viewportHeight,
    headerHeight,
    initialScrollY,
    submitButtonTopInitial: btnRectBefore.top,
    boxTopInitial: boxRectBefore.top,
    boxBottomInitial: boxRectBefore.bottom,
    boxHeight: boxRectBefore.height,
    isBoxInitiallyCutOff: boxRectBefore.bottom > viewportHeight,
    naiveScroll: {
      scrollY: scrollYAfterNaive,
      boxRectTop: boxRectAfterNaive.top,
      hiddenUnderHeader: naiveTopHiddenByHeader,
      obscuredPixels: naiveObscuredPixels
    },
    offsetScroll: {
      scrollY: scrollYAfterOffset,
      boxRectTop: boxRectAfterOffset.top,
      clearOfHeader: offsetTopClearOfHeader,
      distanceFromHeader: offsetTopDistance
    }
  };
})()
"@
    $auditReport.ScrollInvestigation = Eval-Js $scrollEvalScript

    try { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "", [System.Threading.CancellationToken]::None).Wait() } catch {}

} finally {
    Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force $tempProfile -ErrorAction SilentlyContinue
    Stop-Job $httpJob -ErrorAction SilentlyContinue
    Remove-Job $httpJob -ErrorAction SilentlyContinue
}

$auditReport | ConvertTo-Json -Depth 6 | Set-Content -Path $resultsFile -Encoding UTF8
Write-Output "Audit complete. Results saved to $resultsFile"
