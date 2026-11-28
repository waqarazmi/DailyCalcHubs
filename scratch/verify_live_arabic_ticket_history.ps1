param(
    [int]$CdpPort = 9983
)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
$resultsFile = Join-Path $artifactDir "live_arabic_ticket_history_results.json"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_live_ticket_" + [System.Guid]::NewGuid().ToString("N"))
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
    DeploymentLiveCheck = @{}
    LiveArabicPage = @{}
    LiveEnglishPage = @{}
    LiveNightModeContrast = @{}
}

try {
    # 1. Fetch live HTML directly to check code deployment
    $liveHtml = (Invoke-WebRequest -Uri "https://dailycalchubs.com/ar/contact/" -UseBasicParsing -Headers @{ "Cache-Control" = "no-cache" }).Content
    $hasLocalizedCategory = $liveHtml.Contains("function getLocalizedCategory")
    $hasFormatTicketDate = $liveHtml.Contains("function formatTicketDate")
    $results.DeploymentLiveCheck = @{
        HasLocalizedCategory = $hasLocalizedCategory
        HasFormatTicketDate = $hasFormatTicketDate
        DeplomentVerified = ($hasLocalizedCategory -and $hasFormatTicketDate)
    }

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

    # 2. Navigate to live Arabic contact page
    Send-Cmd "Page.navigate" @{ url = "https://dailycalchubs.com/ar/contact/" } | Out-Null
    Start-Sleep -Seconds 3

    # Inject production scenario tickets into localStorage
    $injectProdTickets = @"
(() => {
  const prodTickets = [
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
      subject: 'Calculation error',
      status: 'Needs Review'
    }
  ];

  localStorage.setItem('dch_ticket_history', JSON.stringify(prodTickets));
  renderLocalTicketHistory();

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
    $results.LiveArabicPage = Eval-Js $injectProdTickets

    # Capture Live Light Mode Screenshot
    $ss1 = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "live_prod_ar_contact_tickets_light.png"), [System.Convert]::FromBase64String($ss1.result.data))

    # Switch to Dark Mode on Live Arabic Page
    $liveDarkScript = @"
(() => {
  document.documentElement.setAttribute('data-theme', 'dark');
  localStorage.setItem('dch_theme', 'dark');

  const panel = document.getElementById('ticketHistoryPanel');
  const firstItem = document.querySelector('.ticket-history-item');
  const idEl = firstItem.querySelector('strong');
  const catEl = firstItem.querySelector('div > span');
  const dateEl = firstItem.querySelector('div > div');
  const badgeEl = firstItem.querySelector('.ticket-status-badge');

  return {
    panelBg: window.getComputedStyle(panel).backgroundColor,
    itemBg: window.getComputedStyle(firstItem).backgroundColor,
    catColor: window.getComputedStyle(catEl).color,
    dateColor: window.getComputedStyle(dateEl).color,
    badgeBg: window.getComputedStyle(badgeEl).backgroundColor,
    badgeColor: window.getComputedStyle(badgeEl).color
  };
})()
"@
    $liveDarkData = Eval-Js $liveDarkScript

    $itemBgRgb = Parse-Rgb $liveDarkData.itemBg
    $catColorRgb = Parse-Rgb $liveDarkData.catColor
    $dateColorRgb = Parse-Rgb $liveDarkData.dateColor
    $badgeBgRgb = Parse-Rgb $liveDarkData.badgeBg
    $badgeColorRgb = Parse-Rgb $liveDarkData.badgeColor

    $results.LiveNightModeContrast = @{
      ItemBg = $liveDarkData.itemBg
      CatColor = $liveDarkData.catColor
      CatContrast = Get-ContrastRatio $catColorRgb $itemBgRgb
      DateColor = $liveDarkData.dateColor
      DateContrast = Get-ContrastRatio $dateColorRgb $itemBgRgb
      BadgeBg = $liveDarkData.badgeBg
      BadgeColor = $liveDarkData.badgeColor
      BadgeContrast = Get-ContrastRatio $badgeColorRgb $badgeBgRgb
    }

    # Capture Live Dark Mode Screenshot
    $ss2 = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "live_prod_ar_contact_tickets_dark.png"), [System.Convert]::FromBase64String($ss2.result.data))

    # 3. Verify English page on live production
    Send-Cmd "Page.navigate" @{ url = "https://dailycalchubs.com/contact/" } | Out-Null
    Start-Sleep -Seconds 3

    $liveEnScript = @"
(() => {
  const panel = document.getElementById('ticketHistoryPanel');
  const items = Array.from(document.querySelectorAll('.ticket-history-item')).map(el => {
    const idEl = el.querySelector('strong');
    const catEl = el.querySelector('div > span');
    const dateEl = el.querySelector('div > div');
    const badgeEl = el.querySelector('.ticket-status-badge');
    return {
      id: idEl ? idEl.textContent.trim() : '',
      category: catEl ? catEl.textContent.trim() : '',
      date: dateEl ? dateEl.textContent.trim() : '',
      badge: badgeEl ? badgeEl.textContent.trim() : ''
    };
  });
  return items;
})()
"@
    $results.LiveEnglishPage = Eval-Js $liveEnScript

    try { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "", [System.Threading.CancellationToken]::None).Wait() } catch {}

} finally {
    Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force $tempProfile -ErrorAction SilentlyContinue
}

$results | ConvertTo-Json -Depth 5 | Set-Content -Path $resultsFile -Encoding UTF8
Write-Output "Live production verification completed successfully. Saved to $resultsFile"
