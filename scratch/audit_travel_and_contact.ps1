param(
    [int]$CdpPort = 9979,
    [int]$LocalPort = 8094
)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
$resultsFile = Join-Path $artifactDir "travel_contact_qa_verified_results.json"

Write-Host "Starting local HTTP server on port $LocalPort..."
$localServerProcess = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $LocalPort" -PassThru
Start-Sleep -Seconds 2

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_qa_fixed_" + [System.Guid]::NewGuid().ToString("N"))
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

$qaResults = @{
    TravelArabic = @{}
    TravelEnglish = @{}
    ContactEnglish = @{}
    ContactArabic = @{}
    ValuesTest = @{}
}

try {
    $targetsJson = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json"
    $pageTarget = $targetsJson | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    $wsUri = [System.Uri]::new($pageTarget.webSocketDebuggerUrl)
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync($wsUri, [System.Threading.CancellationToken]::None).Wait()

    $cmdId = 10000
    function Send-Cmd($method, $params = @{}) {
        $script:cmdId++
        $id = $script:cmdId
        $msg = @{ id = $id; method = $method; params = $params } | ConvertTo-Json -Compress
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

    Send-Cmd "Page.enable" | Out-Null
    Send-Cmd "DOM.enable" | Out-Null
    Send-Cmd "CSS.enable" | Out-Null

    function Set-Viewport($w, $h) {
        Send-Cmd "Emulation.setDeviceMetricsOverride" @{
            width = $w; height = $h; deviceScaleFactor = 1; mobile = ($w -lt 600)
        } | Out-Null
    }

    function Navigate-Url($url) {
        Send-Cmd "Page.navigate" @{ url = $url } | Out-Null
        Start-Sleep -Milliseconds 900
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

    function Save-Screenshot($filename) {
        $res = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
        $bytes = [System.Convert]::FromBase64String($res.result.data)
        $path = Join-Path $artifactDir $filename
        [System.IO.File]::WriteAllBytes($path, $bytes)
        Write-Host "Captured screenshot: $filename"
    }

    # ==========================================
    # 1. ARABIC TRAVEL CALCULATOR VERIFICATION
    # ==========================================
    Write-Host "`n--- VERIFYING ARABIC TRAVEL CALCULATOR ---"
    $arTravelUrl = "http://localhost:$LocalPort/ar/travel-booking-calculator/"

    foreach ($view in @(@{Name="Desktop"; W=1280; H=800}, @{Name="Mobile"; W=390; H=844})) {
        Set-Viewport $view.W $view.H
        Navigate-Url $arTravelUrl

        Eval-Js "
            if (typeof switchTravelTab === 'function') switchTravelTab('split');
            if (typeof calculateHubSplit === 'function') calculateHubSplit();
        " | Out-Null
        Start-Sleep -Milliseconds 400

        foreach ($theme in @("light", "dark")) {
            Eval-Js "document.documentElement.setAttribute('data-theme', '$theme'); localStorage.setItem('theme', '$theme');" | Out-Null
            Start-Sleep -Milliseconds 300

            $measJs = @"
            (() => {
                const elSplitVal = document.getElementById('resHubSplitGrandTotal');
                const cardSplit = elSplitVal ? elSplitVal.closest('.travel-result-card') : null;
                const elPersonVal = document.getElementById('resHubPerPersonSplit');
                const cardPerson = elPersonVal ? elPersonVal.closest('.travel-result-card') : null;

                function getStyles(el) {
                    if (!el) return null;
                    const cs = window.getComputedStyle(el);
                    return {
                        color: cs.color,
                        background: cs.backgroundColor,
                        fontSize: cs.fontSize,
                        fontWeight: cs.fontWeight
                    };
                }

                return {
                    splitValText: elSplitVal ? elSplitVal.innerText : null,
                    splitValStyles: getStyles(elSplitVal),
                    splitCardStyles: getStyles(cardSplit),
                    personValText: elPersonVal ? elPersonVal.innerText : null,
                    personValStyles: getStyles(elPersonVal),
                    personCardStyles: getStyles(cardPerson)
                };
            })()
"@
            $res = Eval-Js $measJs
            $cVal = Parse-Rgb $res.splitValStyles.color
            $cBg = Parse-Rgb $res.splitCardStyles.background
            $contrast = Get-ContrastRatio $cVal $cBg

            $key = "$($view.Name)_$theme"
            $qaResults.TravelArabic[$key] = @{
                View = $view.Name
                Theme = $theme
                ValueText = $res.splitValText
                ValColor = $res.splitValStyles.color
                CardBg = $res.splitCardStyles.background
                ContrastRatio = "$contrast : 1"
            }
            Write-Host "Arabic Travel ($key): Value '$($res.splitValText)', Color=$($res.splitValStyles.color), Bg=$($res.splitCardStyles.background), Contrast=$contrast : 1"

            Save-Screenshot "verified_travel_ar_$($view.Name.ToLower())_$theme.png"
        }
    }

    # Test Multiple Values in Dark Mode
    Write-Host "`nTesting Multiple Valid Values on Arabic Travel in Night Mode..."
    Eval-Js "document.documentElement.setAttribute('data-theme', 'dark'); switchTravelTab('split');" | Out-Null
    foreach ($testVal in @(1500, 3000, 6000, 12000)) {
        Eval-Js "setHubSplitBill($testVal);" | Out-Null
        Start-Sleep -Milliseconds 200
        $vRes = Eval-Js "(() => {
            const el = document.getElementById('resHubSplitGrandTotal');
            const card = el.closest('.travel-result-card');
            return {
                text: el.innerText,
                color: window.getComputedStyle(el).color,
                bg: window.getComputedStyle(card).backgroundColor
            };
        })()"
        $cVal = Parse-Rgb $vRes.color
        $cBg = Parse-Rgb $vRes.bg
        $contrast = Get-ContrastRatio $cVal $cBg
        $qaResults.ValuesTest["Amount_$testVal"] = @{
            Input = $testVal
            RenderedText = $vRes.text
            Color = $vRes.color
            Bg = $vRes.bg
            Contrast = "$contrast : 1"
        }
        Write-Host "Value $testVal -> Rendered: '$($vRes.text)', Color=$($vRes.color), Bg=$($vRes.bg), Contrast: $contrast : 1"
    }

    # ==========================================
    # 2. CONTACT PAGES VERIFICATION (EN & AR)
    # ==========================================
    Write-Host "`n--- VERIFYING CONTACT PAGES ---"
    
    # Test EN Contact
    Set-Viewport 1280 800
    Navigate-Url "http://localhost:$LocalPort/contact/"

    # Inject mock tickets (one safe, one review)
    Eval-Js @"
    (() => {
        const mockTickets = [
            {
                id: 'DCH-20261108-8492',
                date: '2026-11-08 14:30 AST',
                category: 'Saudi Iqama Calculator',
                subject: 'Inquiry regarding dependent levy calculation',
                status: 'Auto-Responded',
                isSafe: true
            },
            {
                id: 'DCH-20261108-1120',
                date: '2026-11-08 11:15 AST',
                category: 'Labor Law & Grievance',
                subject: 'End of service gratuity dispute with sponsor',
                status: 'Needs Review',
                isSafe: false
            }
        ];
        localStorage.setItem('dch_ticket_history', JSON.stringify(mockTickets));
        if (typeof renderLocalTicketHistory === 'function') renderLocalTicketHistory();
    })()
"@ | Out-Null
    Start-Sleep -Milliseconds 400

    foreach ($theme in @("light", "dark")) {
        Eval-Js "document.documentElement.setAttribute('data-theme', '$theme'); localStorage.setItem('theme', '$theme');" | Out-Null
        Start-Sleep -Milliseconds 300

        $measJs = @"
        (() => {
            const items = Array.from(document.querySelectorAll('.ticket-history-item'));
            return items.map(item => {
                const badge = item.querySelector('.ticket-status-badge');
                const cardCs = window.getComputedStyle(item);
                const badgeCs = badge ? window.getComputedStyle(badge) : null;
                return {
                    ticketId: item.querySelector('strong')?.innerText,
                    badgeText: badge ? badge.innerText.trim() : null,
                    badgeClass: badge ? badge.className : null,
                    badgeBg: badgeCs ? badgeCs.backgroundColor : null,
                    badgeColor: badgeCs ? badgeCs.color : null,
                    cardBg: cardCs.backgroundColor
                };
            });
        })()
"@
        $res = Eval-Js $measJs
        $qaResults.ContactEnglish[$theme] = $res

        foreach ($t in $res) {
            $cBadgeBg = Parse-Rgb $t.badgeBg
            $cCardBg = Parse-Rgb $t.cardBg
            $cBadgeText = Parse-Rgb $t.badgeColor
            $contrastBadgeOnCard = Get-ContrastRatio $cBadgeBg $cCardBg
            $contrastTextOnBadge = Get-ContrastRatio $cBadgeText $cBadgeBg
            Write-Host "EN Contact ($theme): Ticket=$($t.ticketId), Badge='$($t.badgeText)', Class='$($t.badgeClass)'"
            Write-Host "   BadgeBg=$($t.badgeBg), CardBg=$($t.cardBg) -> TextOnBadge=$contrastTextOnBadge : 1, BadgeOnCard=$contrastBadgeOnCard : 1"
        }

        Save-Screenshot "verified_contact_en_badge_$theme.png"
    }

    # Test AR Contact
    Navigate-Url "http://localhost:$LocalPort/ar/contact/"
    Eval-Js "if (typeof renderLocalTicketHistory === 'function') renderLocalTicketHistory();" | Out-Null
    Start-Sleep -Milliseconds 400

    foreach ($theme in @("light", "dark")) {
        Eval-Js "document.documentElement.setAttribute('data-theme', '$theme'); localStorage.setItem('theme', '$theme');" | Out-Null
        Start-Sleep -Milliseconds 300

        $measJs = @"
        (() => {
            const items = Array.from(document.querySelectorAll('.ticket-history-item'));
            return items.map(item => {
                const badge = item.querySelector('.ticket-status-badge');
                const cardCs = window.getComputedStyle(item);
                const badgeCs = badge ? window.getComputedStyle(badge) : null;
                return {
                    ticketId: item.querySelector('strong')?.innerText,
                    badgeText: badge ? badge.innerText.trim() : null,
                    badgeClass: badge ? badge.className : null,
                    badgeBg: badgeCs ? badgeCs.backgroundColor : null,
                    badgeColor: badgeCs ? badgeCs.color : null,
                    cardBg: cardCs.backgroundColor
                };
            });
        })()
"@
        $res = Eval-Js $measJs
        $qaResults.ContactArabic[$theme] = $res

        foreach ($t in $res) {
            $cBadgeBg = Parse-Rgb $t.badgeBg
            $cCardBg = Parse-Rgb $t.cardBg
            $cBadgeText = Parse-Rgb $t.badgeColor
            $contrastBadgeOnCard = Get-ContrastRatio $cBadgeBg $cCardBg
            $contrastTextOnBadge = Get-ContrastRatio $cBadgeText $cBadgeBg
            Write-Host "AR Contact ($theme): Ticket=$($t.ticketId), Badge='$($t.badgeText)', Class='$($t.badgeClass)'"
            Write-Host "   BadgeBg=$($t.badgeBg), CardBg=$($t.cardBg) -> TextOnBadge=$contrastTextOnBadge : 1, BadgeOnCard=$contrastBadgeOnCard : 1"
        }

        Save-Screenshot "verified_contact_ar_badge_$theme.png"
    }

    $qaResults | ConvertTo-Json -Depth 6 | Set-Content -Path $resultsFile -Encoding UTF8
    Write-Host "`nSaved verified QA results to: $resultsFile"

} finally {
    try { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Stop-Process -Id $localServerProcess.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
