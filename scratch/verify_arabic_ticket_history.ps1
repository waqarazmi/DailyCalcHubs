param(
    [int]$CdpPort = 9982
)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
$resultsFile = Join-Path $artifactDir "arabic_ticket_history_qa_results.json"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_qa_ticket_" + [System.Guid]::NewGuid().ToString("N"))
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

$results = @{
    RenderTests = @()
    ToggleTest = @{}
    ContrastTests = @{}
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

    $localPath = ("file:///" + (Resolve-Path "ar/contact/index.html").Path.Replace("\", "/"))
    Send-Cmd "Page.navigate" @{ url = $localPath } | Out-Null
    Start-Sleep -Seconds 2

    # Inject theme.css to enable local dark mode styling
    $themeCss = [System.IO.File]::ReadAllText((Resolve-Path "theme.css").Path)
    $injectCssScript = @"
(() => {
  const s = document.createElement('style');
  s.id = 'local-theme-css';
  s.textContent = $($themeCss | ConvertTo-Json);
  document.head.appendChild(s);
})()
"@
    Eval-Js $injectCssScript | Out-Null

    # Inject test tickets in localStorage and re-render
    $injectScript = @"
(() => {
  const sampleTickets = [
    {
      id: 'DCH-20261107-7293',
      category: 'Calculator Feedback',
      date: 'Nov 7, 2026, 8:52 PM AST',
      subject: 'Inquiry on formulas',
      status: 'Auto-Responded'
    },
    {
      id: 'DCH-20261108-1122',
      category: 'Report an Error',
      date: 'Nov 8, 2026, 3:15 PM AST',
      subject: 'Discrepancy in fee',
      status: 'Needs Review'
    },
    {
      id: 'DCH-20261108-3344',
      category: 'General Question',
      date: '2026-11-08T10:00:00Z',
      subject: 'Support hours',
      status: 'Received'
    },
    {
      id: 'DCH-20261107-9999',
      category: '\u0645\u0644\u0627\u062D\u0638\u0627\u062A \u062D\u0648\u0644 \u0627\u0644\u062D\u0627\u0633\u0628\u0629',
      date: '\u0667 \u0646\u0648\u0641\u0645\u0628\u0631 \u0662\u0660\u0662\u0666 \u0664:\u0663\u0660 \u0645 \u0628\u062A\u0648\u0642\u064A\u062A \u0645\u0643\u0629',
      subject: 'استفسار مالي',
      status: '\u062A\u0645 \u0627\u0644\u0631\u062F \u062A\u0644\u0642\u0627\u0626\u064A\u0627\u064B'
    }
  ];

  localStorage.setItem('dch_ticket_history', JSON.stringify(sampleTickets));
  renderLocalTicketHistory();

  // Return rendered items
  const items = Array.from(document.querySelectorAll('.ticket-history-item')).map(el => {
    const idEl = el.querySelector('strong');
    const catEl = el.querySelector('div > span');
    const dateEl = el.querySelector('div > div');
    const badgeEl = el.querySelector('.ticket-status-badge');
    return {
      id: idEl ? idEl.textContent.trim() : '',
      category: catEl ? catEl.textContent.trim() : '',
      date: dateEl ? dateEl.textContent.trim() : '',
      badge: badgeEl ? badgeEl.textContent.trim() : '',
      badgeClass: badgeEl ? badgeEl.className : ''
    };
  });

  return items;
})()
"@

    $results.RenderTests = Eval-Js $injectScript

    # Take screenshot in Light Mode
    $ss1 = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_ar_contact_tickets_light.png"), [System.Convert]::FromBase64String($ss1.result.data))

    # Test Accordion Toggle
    $toggleScript = @"
(() => {
  const toggleBtn = document.getElementById('ticketHistoryToggle');
  const listDiv = document.getElementById('ticketHistoryList');
  const chevron = document.getElementById('ticketHistoryChevron');
  
  const initialDisplay = window.getComputedStyle(listDiv).display;
  toggleBtn.click();
  const afterFirstClick = listDiv.style.display;
  const chevronFirst = chevron.className;
  toggleBtn.click();
  const afterSecondClick = listDiv.style.display;
  const chevronSecond = chevron.className;

  return {
    initialDisplay,
    afterFirstClick,
    chevronFirst,
    afterSecondClick,
    chevronSecond
  };
})()
"@
    $results.ToggleTest = Eval-Js $toggleScript

    # Switch to Dark Mode & Measure Contrast
    $darkModeScript = @"
(() => {
  document.documentElement.setAttribute('data-theme', 'dark');
  localStorage.setItem('dch_theme', 'dark');

  const panel = document.getElementById('ticketHistoryPanel');
  const panelStyle = window.getComputedStyle(panel);

  const firstItem = document.querySelector('.ticket-history-item');
  const itemStyle = window.getComputedStyle(firstItem);
  const idEl = firstItem.querySelector('strong');
  const catEl = firstItem.querySelector('div > span');
  const dateEl = firstItem.querySelector('div > div');
  const badgeEl = firstItem.querySelector('.ticket-status-badge');

  return {
    panelBg: panelStyle.backgroundColor,
    itemBg: itemStyle.backgroundColor,
    idColor: window.getComputedStyle(idEl).color,
    catColor: window.getComputedStyle(catEl).color,
    dateColor: window.getComputedStyle(dateEl).color,
    badgeBg: window.getComputedStyle(badgeEl).backgroundColor,
    badgeColor: window.getComputedStyle(badgeEl).color
  };
})()
"@
    $darkData = Eval-Js $darkModeScript

    $itemBgRgb = Parse-Rgb $darkData.itemBg
    $catColorRgb = Parse-Rgb $darkData.catColor
    $dateColorRgb = Parse-Rgb $darkData.dateColor
    $badgeBgRgb = Parse-Rgb $darkData.badgeBg
    $badgeColorRgb = Parse-Rgb $darkData.badgeColor

    $results.ContrastTests = @{
      ItemBg = $darkData.itemBg
      CatColor = $darkData.catColor
      CatContrast = Get-ContrastRatio $catColorRgb $itemBgRgb
      DateColor = $darkData.dateColor
      DateContrast = Get-ContrastRatio $dateColorRgb $itemBgRgb
      BadgeBg = $darkData.badgeBg
      BadgeColor = $darkData.badgeColor
      BadgeContrast = Get-ContrastRatio $badgeColorRgb $badgeBgRgb
    }

    # Take screenshot in Dark Mode
    $ss2 = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_ar_contact_tickets_dark.png"), [System.Convert]::FromBase64String($ss2.result.data))

    # Mobile Layout Verification
    Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 390; height = 844; deviceScaleFactor = 2; mobile = $true } | Out-Null
    Start-Sleep -Milliseconds 500
    $ss3 = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_ar_contact_tickets_mobile_dark.png"), [System.Convert]::FromBase64String($ss3.result.data))

    try { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "", [System.Threading.CancellationToken]::None).Wait() } catch {}

} finally {
    Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force $tempProfile -ErrorAction SilentlyContinue
}

$results | ConvertTo-Json -Depth 5 | Set-Content -Path $resultsFile -Encoding UTF8
Write-Output "QA completed successfully. Results saved to $resultsFile"
