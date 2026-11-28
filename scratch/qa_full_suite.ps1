param([int]$HttpPort = 8089, [int]$CdpPort = 9889)
$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}
$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_qa_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 600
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

    $dynamicPages = @(
        # English (7)
        @{ path = "/saudi-remittance-calculator/"; name = "EN Hub" },
        @{ path = "/saudi-remittance-calculator/sar-to-inr/"; name = "EN SAR to INR" },
        @{ path = "/saudi-remittance-calculator/sar-to-pkr/"; name = "EN SAR to PKR" },
        @{ path = "/saudi-remittance-calculator/sar-to-bdt/"; name = "EN SAR to BDT" },
        @{ path = "/saudi-remittance-calculator/sar-to-php/"; name = "EN SAR to PHP" },
        @{ path = "/saudi-remittance-calculator/sar-to-npr/"; name = "EN SAR to NPR" },
        @{ path = "/saudi-remittance-calculator/sar-to-lkr/"; name = "EN SAR to LKR" },
        # Arabic (7)
        @{ path = "/ar/saudi-remittance-calculator/"; name = "AR Hub" },
        @{ path = "/ar/saudi-remittance-calculator/sar-to-inr/"; name = "AR SAR to INR" },
        @{ path = "/ar/saudi-remittance-calculator/sar-to-pkr/"; name = "AR SAR to PKR" },
        @{ path = "/ar/saudi-remittance-calculator/sar-to-bdt/"; name = "AR SAR to BDT" },
        @{ path = "/ar/saudi-remittance-calculator/sar-to-php/"; name = "AR SAR to PHP" },
        @{ path = "/ar/saudi-remittance-calculator/sar-to-npr/"; name = "AR SAR to NPR" },
        @{ path = "/ar/saudi-remittance-calculator/sar-to-lkr/"; name = "AR SAR to LKR" }
    )

    $staticPages = @(
        @{ path = "/saudi-remittance-calculator/remittance-comparison/"; name = "EN Static Comparison" },
        @{ path = "/ar/saudi-remittance-calculator/remittance-comparison/"; name = "AR Static Comparison" }
    )

    $nonSpeedPages = @(
        @{ path = "/saudi-remittance-calculator/remittance-fee/"; name = "EN Remittance Fee" },
        @{ path = "/ar/saudi-remittance-calculator/remittance-fee/"; name = "AR Remittance Fee" },
        @{ path = "/saudi-remittance-calculator/live-sar-exchange-rate/"; name = "EN FX Board" },
        @{ path = "/ar/saudi-remittance-calculator/live-sar-exchange-rate/"; name = "AR FX Board" },
        @{ path = "/saudi-remittance-calculator/saudi-to-india-remittance-guide/"; name = "EN Guide" },
        @{ path = "/ar/saudi-remittance-calculator/saudi-to-india-remittance-guide/"; name = "AR Guide" }
    )

    $results = @{
        dynamicPages = @()
        staticPages = @()
        nonSpeedPages = @()
        allPassed = $true
        failureDetails = @()
    }

    # Evaluate helper JS function string
    $evalScript = @"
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

        const table = document.querySelector('table.provider-table');
        if (!table) return { error: 'table.provider-table not found' };

        const rows = Array.from(table.querySelectorAll('tbody tr'));
        const providers = rows.map((tr, idx) => {
            const nameEl = tr.querySelector('.provider-name-cell strong') || tr.querySelector('strong');
            const name = nameEl ? nameEl.innerText.trim() : ('Row ' + idx);
            const speedTd = tr.querySelector('.provider-cell-speed');
            if (!speedTd) return { name, error: 'no .provider-cell-speed' };

            const span = speedTd.querySelector('span');
            const targetEl = span || speedTd;
            const fgRgb = parseColor(window.getComputedStyle(targetEl).color);
            const bgRgb = getEffectiveBg(speedTd);
            const ratio = contrast(fgRgb, bgRgb);
            const fs = window.getComputedStyle(targetEl).fontSize;
            const text = speedTd.innerText.trim();

            const beforeContent = window.getComputedStyle(speedTd, '::before').content;
            const beforeColor = window.getComputedStyle(speedTd, '::before').color;

            return {
                name,
                text,
                color: window.getComputedStyle(targetEl).color,
                effectiveBg: 'rgb(' + bgRgb.r + ', ' + bgRgb.g + ', ' + bgRgb.b + ')',
                fontSize: fs,
                contrastRatio: ratio,
                passesAA: parseFloat(ratio) >= 4.5,
                beforeLabel: beforeContent,
                beforeColor: beforeColor
            };
        });

        return { providers };
    })()
"@

    # 1. TEST ALL 14 DYNAMIC PAGES
    Write-Output "=== TESTING 14 DYNAMIC COMPARISON PAGES ==="
    foreach ($pg in $dynamicPages) {
        $url = "http://localhost:$HttpPort$($pg.path)"
        Send-Cmd "Page.navigate" @{ url = $url } | Out-Null
        Start-Sleep -Seconds 1

        foreach ($mode in @("dark", "light")) {
            Eval "document.documentElement.setAttribute('data-theme', '$mode'); localStorage.setItem('theme', '$mode');" | Out-Null
            Start-Sleep -Milliseconds 150

            foreach ($vp in @(
                @{ name = "desktop"; w = 1280; h = 800; mobile = $false },
                @{ name = "mobile"; w = 390; h = 844; mobile = $true }
            )) {
                Send-Cmd "Emulation.setDeviceMetricsOverride" @{
                    width = $vp.w
                    height = $vp.h
                    deviceScaleFactor = 2.0
                    mobile = $vp.mobile
                } | Out-Null
                Start-Sleep -Milliseconds 100

                $res = Eval $evalScript

                $pageRes = [PSCustomObject]@{
                    Page = $pg.name
                    Path = $pg.path
                    Mode = $mode
                    Viewport = $vp.name
                    Providers = $res.providers
                }
                $results.dynamicPages += $pageRes

                # Verify requirements
                if ($mode -eq "dark") {
                    foreach ($p in $res.providers) {
                        $isBarq = $p.name -match "Barq|برق"
                        if (-not $isBarq) {
                            # Must be rgb(148, 163, 184) and contrast >= 4.5
                            if ($p.color -ne "rgb(148, 163, 184)") {
                                $results.allPassed = $false
                                $results.failureDetails += "$($pg.name) [$($vp.name)] Dark Mode non-instant provider '$($p.name)' color is '$($p.color)', expected 'rgb(148, 163, 184)'"
                            }
                            if (-not $p.passesAA) {
                                $results.allPassed = $false
                                $results.failureDetails += "$($pg.name) [$($vp.name)] Dark Mode non-instant provider '$($p.name)' failed AA: contrast $($p.contrastRatio):1"
                            }
                        } else {
                            # Barq instant: must be green and contrast >= 4.5
                            if ($p.color -ne "rgb(22, 163, 74)") {
                                $results.allPassed = $false
                                $results.failureDetails += "$($pg.name) [$($vp.name)] Dark Mode Barq color is '$($p.color)', expected 'rgb(22, 163, 74)'"
                            }
                            if (-not $p.passesAA) {
                                $results.allPassed = $false
                                $results.failureDetails += "$($pg.name) [$($vp.name)] Dark Mode Barq failed AA: contrast $($p.contrastRatio):1"
                            }
                        }
                    }
                } elseif ($mode -eq "light") {
                    foreach ($p in $res.providers) {
                        $isBarq = $p.name -match "Barq|برق"
                        if (-not $isBarq) {
                            # Light mode must preserve rgb(100, 116, 139)
                            if ($p.color -ne "rgb(100, 116, 139)") {
                                $results.allPassed = $false
                                $results.failureDetails += "$($pg.name) [$($vp.name)] Light Mode non-instant provider '$($p.name)' color is '$($p.color)', expected 'rgb(100, 116, 139)'"
                            }
                        } else {
                            if ($p.color -ne "rgb(22, 163, 74)") {
                                $results.allPassed = $false
                                $results.failureDetails += "$($pg.name) [$($vp.name)] Light Mode Barq color is '$($p.color)', expected 'rgb(22, 163, 74)'"
                            }
                        }
                    }
                }
            }
        }
        Write-Output "  -> Checked $($pg.name)"
    }

    # 2. TEST STATIC COMPARISON PAGES (REGRESSION CHECK)
    Write-Output "=== TESTING STATIC COMPARISON PAGES (REGRESSION CHECK) ==="
    foreach ($pg in $staticPages) {
        $url = "http://localhost:$HttpPort$($pg.path)"
        Send-Cmd "Page.navigate" @{ url = $url } | Out-Null
        Start-Sleep -Seconds 1

        foreach ($mode in @("dark", "light")) {
            Eval "document.documentElement.setAttribute('data-theme', '$mode'); localStorage.setItem('theme', '$mode');" | Out-Null
            Start-Sleep -Milliseconds 150

            $staticEval = Eval @"
            (() => {
                const rows = Array.from(document.querySelectorAll('table.provider-table tbody tr'));
                return rows.map(tr => {
                    const name = tr.querySelector('.provider-name-cell strong')?.innerText?.trim() || '';
                    const tds = Array.from(tr.querySelectorAll('td'));
                    const speedTd = tds[4]; // 5th column
                    const span = speedTd ? speedTd.querySelector('span') : null;
                    const target = span || speedTd;
                    return {
                        name,
                        color: target ? window.getComputedStyle(target).color : '',
                        hasSpan: !!span
                    };
                });
            })()
"@
            $results.staticPages += [PSCustomObject]@{
                Page = $pg.name
                Mode = $mode
                Rows = $staticEval
            }
            # Verify dark mode non-instant providers in static table did NOT get overridden to #94a3b8 (they should be rgb(248, 250, 252))
            if ($mode -eq "dark") {
                foreach ($r in $staticEval) {
                    $isBarq = $r.name -match "Barq|برق"
                    if (-not $isBarq) {
                        if ($r.color -ne "rgb(248, 250, 252)") {
                            $results.allPassed = $false
                            $results.failureDetails += "Static page $($pg.name) Dark Mode provider '$($r.name)' was altered to '$($r.color)', expected 'rgb(248, 250, 252)'"
                        }
                    }
                }
            }
        }
        Write-Output "  -> Checked $($pg.name)"
    }

    # 3. TEST NON-SPEED PAGES (REGRESSION CHECK)
    Write-Output "=== TESTING NON-SPEED REMITTANCE PAGES (REGRESSION CHECK) ==="
    foreach ($pg in $nonSpeedPages) {
        $url = "http://localhost:$HttpPort$($pg.path)"
        Send-Cmd "Page.navigate" @{ url = $url } | Out-Null
        Start-Sleep -Seconds 1

        $chk = Eval @"
        (() => {
            const speedCells = document.querySelectorAll('.provider-cell-speed');
            return { speedCellCount: speedCells.length };
        })()
"@
        $results.nonSpeedPages += [PSCustomObject]@{
            Page = $pg.name
            SpeedCells = $chk.speedCellCount
        }
        if ($chk.speedCellCount -ne 0) {
            $results.allPassed = $false
            $results.failureDetails += "Non-speed page $($pg.name) unexpectedly contains .provider-cell-speed!"
        }
        Write-Output "  -> Checked $($pg.name)"
    }

    $results | ConvertTo-Json -Depth 6 | Out-File -FilePath "scratch/qa_suite_results.json" -Encoding utf8

    Write-Output ""
    Write-Output "=========================================================="
    if ($results.allPassed) {
        Write-Output "QA STATUS: ALL 14 DYNAMIC PAGES + STATIC + REGRESSION PASSED 100%!"
    } else {
        Write-Output "QA STATUS: FAILURES DETECTED!"
        $results.failureDetails | ForEach-Object { Write-Output "  - $_" }
    }
    Write-Output "=========================================================="

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
    try { Stop-Process -Id $server.Id -Force } catch {}
}
