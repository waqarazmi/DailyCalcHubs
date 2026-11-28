param([int]$HttpPort = 8089, [int]$CdpPort = 9886)
$ErrorActionPreference = "Stop"

# Stop existing processes
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

# Start local HTTP server
$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_speed_test2_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 200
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

    $pages = @(
        @{ url = "http://localhost:$HttpPort/saudi-remittance-calculator/"; name = "Dynamic Hub EN" },
        @{ url = "http://localhost:$HttpPort/ar/saudi-remittance-calculator/"; name = "Dynamic Hub AR" },
        @{ url = "http://localhost:$HttpPort/saudi-remittance-calculator/remittance-comparison/"; name = "Static Comparison EN" },
        @{ url = "http://localhost:$HttpPort/ar/saudi-remittance-calculator/remittance-comparison/"; name = "Static Comparison AR" }
    )

    $results = @()

    foreach ($pg in $pages) {
        Write-Output "Auditing $($pg.name)..."
        Send-Cmd "Page.navigate" @{ url = $pg.url } | Out-Null
        Start-Sleep -Seconds 2

        foreach ($mode in @("light", "dark")) {
            Eval "document.documentElement.setAttribute('data-theme', '$mode'); localStorage.setItem('theme', '$mode');" | Out-Null
            Start-Sleep -Milliseconds 300

            $data = Eval @"
            (() => {
                function parseColor(str) {
                    const m = str.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)(?:,\s*([\d.]+))?\)/);
                    if (!m) return { r: 0, g: 0, b: 0, a: 1 };
                    return { r: parseInt(m[1]), g: parseInt(m[2]), b: parseInt(m[3]), a: m[4] !== undefined ? parseFloat(m[4]) : 1 };
                }

                function blend(fg, bg) {
                    const a = fg.a;
                    return {
                        r: Math.round(fg.r * a + bg.r * (1 - a)),
                        g: Math.round(fg.g * a + bg.g * (1 - a)),
                        b: Math.round(fg.b * a + bg.b * (1 - a))
                    };
                }

                function getLuminance(rgb) {
                    const a = [rgb.r, rgb.g, rgb.b].map(v => {
                        v /= 255;
                        return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
                    });
                    return a[0] * 0.2126 + a[1] * 0.7152 + a[2] * 0.0722;
                }

                function contrast(c1, c2) {
                    const l1 = getLuminance(c1);
                    const l2 = getLuminance(c2);
                    const lighter = Math.max(l1, l2);
                    const darker = Math.min(l1, l2);
                    return ((lighter + 0.05) / (darker + 0.05)).toFixed(2);
                }

                function getEffectiveBg(el) {
                    let cur = el;
                    let layers = [];
                    while (cur && cur !== document.documentElement) {
                        const bgStr = window.getComputedStyle(cur).backgroundColor;
                        const c = parseColor(bgStr);
                        if (c.a > 0) {
                            layers.push(c);
                            if (c.a === 1) break;
                        }
                        cur = cur.parentElement;
                    }
                    if (layers.length === 0 || layers[layers.length - 1].a < 1) {
                        const rootBg = parseColor(window.getComputedStyle(document.body).backgroundColor);
                        layers.push(rootBg.a === 1 ? rootBg : { r: 255, g: 255, b: 255, a: 1 });
                    }
                    let res = layers[layers.length - 1];
                    for (let i = layers.length - 2; i >= 0; i--) {
                        res = blend(layers[i], res);
                    }
                    return res;
                }

                const table = document.querySelector('table.provider-table') || document.querySelector('table.data-table');
                if (!table) return { error: 'table not found' };

                // Find speed column index
                let speedColIdx = -1;
                const ths = Array.from(table.querySelectorAll('thead th'));
                ths.forEach((th, i) => {
                    const t = th.innerText.trim();
                    if (t.includes('Speed') || t.includes('سرعة')) {
                        speedColIdx = i;
                    }
                });

                const thEl = speedColIdx >= 0 ? ths[speedColIdx] : null;
                const thStyle = thEl ? {
                    text: thEl.innerText.trim(),
                    color: window.getComputedStyle(thEl).color,
                    bg: window.getComputedStyle(thEl).backgroundColor,
                    fontSize: window.getComputedStyle(thEl).fontSize
                } : null;

                const rows = Array.from(table.querySelectorAll('tbody tr'));
                const providers = rows.map((tr, rIdx) => {
                    const tds = Array.from(tr.querySelectorAll('td'));
                    let speedTd = null;
                    if (speedColIdx >= 0 && tds[speedColIdx]) {
                        speedTd = tds[speedColIdx];
                    } else {
                        speedTd = tr.querySelector('.provider-cell-speed') || tds.find(td => {
                            const l = td.getAttribute('data-label') || '';
                            return l.includes('Speed') || l.includes('سرعة');
                        });
                    }

                    const nameEl = tr.querySelector('.provider-name-cell strong') || tr.querySelector('strong');
                    const name = nameEl ? nameEl.innerText.trim() : ('Provider ' + rIdx);

                    if (!speedTd) return { name, error: 'speed cell not found' };

                    const span = speedTd.querySelector('span');
                    const textEl = span || speedTd;
                    const fgRgb = parseColor(window.getComputedStyle(textEl).color);
                    const bgRgb = getEffectiveBg(speedTd);
                    const ratio = contrast(fgRgb, bgRgb);
                    const fs = window.getComputedStyle(textEl).fontSize;

                    return {
                        name,
                        speedText: speedTd.innerText.trim(),
                        rawHtml: speedTd.innerHTML.trim(),
                        hasSpan: !!span,
                        color: window.getComputedStyle(textEl).color,
                        effectiveBg: 'rgb(' + bgRgb.r + ', ' + bgRgb.g + ', ' + bgRgb.b + ')',
                        fontSize: fs,
                        contrastRatio: ratio,
                        passesAA: parseFloat(ratio) >= 4.5
                    };
                });

                return { th: thStyle, providers };
            })()
"@
            $results += [PSCustomObject]@{
                Page = $pg.name
                Url = $pg.url
                Mode = $mode
                Data = $data
            }
        }
    }

    $results | ConvertTo-Json -Depth 6 | Out-File -FilePath "scratch/speed_detailed_audit.json" -Encoding utf8
    Write-Output "Saved to scratch/speed_detailed_audit.json"

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
    try { Stop-Process -Id $server.Id -Force } catch {}
}
