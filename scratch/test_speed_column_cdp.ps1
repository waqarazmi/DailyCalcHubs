param([int]$HttpPort = 8089, [int]$CdpPort = 9886)
$ErrorActionPreference = "Stop"

# Stop existing processes
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

# Start local HTTP server
$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_speed_test_" + [System.Guid]::NewGuid().ToString("N"))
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

try {
    $targetsJson = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json"
    $pageTarget = $targetsJson | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    $wsUri = [System.Uri]::new($pageTarget.webSocketDebuggerUrl)
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync($wsUri, [System.Threading.CancellationToken]::None).Wait()

    $cmdId = 100
    function Send-Cmd($method, $params = @{}) {
        $script:cmdId++
        $id = $script:cmdId
        $msg = @{ id = $id; method = $method; params = $params } | ConvertTo-Json -Compress
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($msg)
        $ws.SendAsync([System.ArraySegment[byte]]::new($bytes), [System.Net.WebSockets.WebSocketMessageType]::Text, $true, [System.Threading.CancellationToken]::None).Wait()
        $buf = New-Object byte[] 2097152
        while ($true) {
            $ms = New-Object System.IO.MemoryStream
            do {
                $seg = [System.ArraySegment[byte]]::new($buf)
                $res = $ws.ReceiveAsync($seg, [System.Threading.CancellationToken]::None).Result
                $ms.Write($buf, 0, $res.Count)
            } while (-not $res.EndOfMessage)
            $p = [System.Text.Encoding]::UTF8.GetString($ms.ToArray()) | ConvertFrom-Json
            if ($p.id -eq $id) { return $p }
        }
    }

    function Eval($expr) {
        $r = Send-Cmd "Runtime.evaluate" @{ expression = $expr; returnByValue = $true; awaitPromise = $true }
        if ($r.result -and $r.result.result) { return $r.result.result.value }
        return $null
    }

    Send-Cmd "Page.enable" | Out-Null
    Send-Cmd "DOM.enable" | Out-Null

    $pagesToTest = @(
        @{ url = "http://localhost:$HttpPort/saudi-remittance-calculator/"; type = "Dynamic EN Hub" },
        @{ url = "http://localhost:$HttpPort/ar/saudi-remittance-calculator/"; type = "Dynamic AR Hub" },
        @{ url = "http://localhost:$HttpPort/saudi-remittance-calculator/sar-to-inr/"; type = "Dynamic EN Corridor" },
        @{ url = "http://localhost:$HttpPort/ar/saudi-remittance-calculator/sar-to-inr/"; type = "Dynamic AR Corridor" },
        @{ url = "http://localhost:$HttpPort/saudi-remittance-calculator/remittance-comparison/"; type = "Static EN Comparison" },
        @{ url = "http://localhost:$HttpPort/ar/saudi-remittance-calculator/remittance-comparison/"; type = "Static AR Comparison" }
    )

    $allResults = @()

    foreach ($pageInfo in $pagesToTest) {
        $url = $pageInfo.url
        $type = $pageInfo.type
        Write-Output "Testing $type : $url"

        Send-Cmd "Page.navigate" @{ url = $url } | Out-Null
        Start-Sleep -Seconds 2

        # Test both desktop and mobile, light and dark
        $modes = @("light", "dark")
        $viewports = @(
            @{ name = "desktop"; width = 1280; height = 900; mobile = $false },
            @{ name = "mobile"; width = 390; height = 844; mobile = $true }
        )

        foreach ($vp in $viewports) {
            Send-Cmd "Emulation.setDeviceMetricsOverride" @{
                width = $vp.width
                height = $vp.height
                deviceScaleFactor = 2.0
                mobile = $vp.mobile
            } | Out-Null

            foreach ($mode in $modes) {
                # Set theme
                Eval @"
                (() => {
                    document.documentElement.setAttribute('data-theme', '$mode');
                    localStorage.setItem('theme', '$mode');
                    // Ensure table is hydrated if dynamic
                    if (window.DailyCalcRemittance && typeof window.DailyCalcRemittance.renderTable === 'function') {
                        // Table may already be rendered
                    }
                })()
"@ | Out-Null
                Start-Sleep -Milliseconds 300

                $analysis = Eval @"
                (() => {
                    function getLuminance(r, g, b) {
                        const a = [r, g, b].map(v => {
                            v /= 255;
                            return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
                        });
                        return a[0] * 0.2126 + a[1] * 0.7152 + a[2] * 0.0722;
                    }
                    function parseRgb(colorStr) {
                        const match = colorStr.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)/);
                        if (!match) return { r: 0, g: 0, b: 0 };
                        return { r: parseInt(match[1]), g: parseInt(match[2]), b: parseInt(match[3]) };
                    }
                    function contrastRatio(rgb1, rgb2) {
                        const l1 = getLuminance(rgb1.r, rgb1.g, rgb1.b);
                        const l2 = getLuminance(rgb2.r, rgb2.g, rgb2.b);
                        const lighter = Math.max(l1, l2);
                        const darker = Math.min(l1, l2);
                        return ((lighter + 0.05) / (darker + 0.05)).toFixed(2);
                    }

                    // Find table
                    const table = document.querySelector('table.provider-table') || document.querySelector('table.data-table');
                    if (!table) return { error: 'No table found' };

                    // Find Speed th
                    let speedTh = null;
                    const ths = Array.from(table.querySelectorAll('th'));
                    for (const th of ths) {
                        const txt = th.innerText.trim();
                        if (txt.includes('Speed') || txt.includes('سرعة')) {
                            speedTh = th;
                            break;
                        }
                    }

                    let thData = null;
                    if (speedTh) {
                        const cs = window.getComputedStyle(speedTh);
                        thData = {
                            text: speedTh.innerText.trim(),
                            color: cs.color,
                            backgroundColor: cs.backgroundColor,
                            fontSize: cs.fontSize,
                            fontWeight: cs.fontWeight
                        };
                    }

                    // Find rows
                    const rows = Array.from(table.querySelectorAll('tbody tr'));
                    const rowData = rows.map((tr, idx) => {
                        // find speed cell
                        let speedTd = tr.querySelector('.provider-cell-speed') || tr.querySelector('td[data-label="Speed"]') || tr.querySelector('td[data-label="سرعة الإيداع"]');
                        // if not found by selector, try matching data-label
                        if (!speedTd) {
                            const tds = Array.from(tr.querySelectorAll('td'));
                            speedTd = tds.find(td => {
                                const dl = td.getAttribute('data-label') || '';
                                return dl.includes('Speed') || dl.includes('سرعة');
                            });
                        }

                        // find provider name
                        const nameEl = tr.querySelector('.provider-name-cell') || tr.querySelector('strong');
                        const providerName = nameEl ? nameEl.innerText.trim() : ('Row ' + idx);

                        if (!speedTd) {
                            return { providerName, error: 'No speed cell' };
                        }

                        const tdCs = window.getComputedStyle(speedTd);
                        const span = speedTd.querySelector('span');
                        const icon = speedTd.querySelector('i');
                        const targetEl = span || speedTd;
                        const targetCs = window.getComputedStyle(targetEl);

                        // Find effective background
                        let bgEl = speedTd;
                        let bg = window.getComputedStyle(bgEl).backgroundColor;
                        if (bg === 'rgba(0, 0, 0, 0)' || bg === 'transparent') {
                            bgEl = tr;
                            bg = window.getComputedStyle(bgEl).backgroundColor;
                        }
                        if (bg === 'rgba(0, 0, 0, 0)' || bg === 'transparent') {
                            let parent = tr.parentElement;
                            while (parent && (bg === 'rgba(0, 0, 0, 0)' || bg === 'transparent')) {
                                bg = window.getComputedStyle(parent).backgroundColor;
                                parent = parent.parentElement;
                            }
                        }

                        const textRgb = parseRgb(targetCs.color);
                        const bgRgb = parseRgb(bg);
                        const ratio = contrastRatio(textRgb, bgRgb);

                        // Mobile label pseudo element style
                        const beforeContent = window.getComputedStyle(speedTd, '::before').content;
                        const beforeColor = window.getComputedStyle(speedTd, '::before').color;

                        return {
                            providerName,
                            cellText: speedTd.innerText.trim(),
                            innerHtml: speedTd.innerHTML.trim(),
                            hasSpan: !!span,
                            hasIcon: !!icon,
                            computedColor: targetCs.color,
                            computedBg: bg,
                            fontSize: targetCs.fontSize,
                            fontWeight: targetCs.fontWeight,
                            contrastAgainstBg: ratio,
                            passesAa: parseFloat(ratio) >= 4.5,
                            mobileBeforeLabel: beforeContent,
                            mobileBeforeColor: beforeColor
                        };
                    });

                    return {
                        th: thData,
                        rows: rowData
                    };
                })()
"@

                $allResults += [PSCustomObject]@{
                    Page = $type
                    Url = $url
                    Viewport = $vp.name
                    Mode = $mode
                    Analysis = $analysis
                }
            }
        }
    }

    $allResults | ConvertTo-Json -Depth 6 | Out-File -FilePath "scratch/speed_audit_cdp_results.json" -Encoding utf8
    Write-Output "Results written to scratch/speed_audit_cdp_results.json"

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
    try { Stop-Process -Id $server.Id -Force } catch {}
}
