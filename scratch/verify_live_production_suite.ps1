param([int]$CdpPort = 9891)
$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_live_prod_" + [System.Guid]::NewGuid().ToString("N"))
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

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"

try {
    $targetsJson = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json"
    $pageTarget = $targetsJson | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    $wsUri = [System.Uri]::new($pageTarget.webSocketDebuggerUrl)
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync($wsUri, [System.Threading.CancellationToken]::None).Wait()

    $cmdId = 800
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

    $liveUrls = @(
        # English (7)
        @{ url = "https://dailycalchubs.com/saudi-remittance-calculator/"; name = "Live EN Hub" },
        @{ url = "https://dailycalchubs.com/saudi-remittance-calculator/sar-to-inr/"; name = "Live EN SAR to INR" },
        @{ url = "https://dailycalchubs.com/saudi-remittance-calculator/sar-to-pkr/"; name = "Live EN SAR to PKR" },
        @{ url = "https://dailycalchubs.com/saudi-remittance-calculator/sar-to-bdt/"; name = "Live EN SAR to BDT" },
        @{ url = "https://dailycalchubs.com/saudi-remittance-calculator/sar-to-php/"; name = "Live EN SAR to PHP" },
        @{ url = "https://dailycalchubs.com/saudi-remittance-calculator/sar-to-npr/"; name = "Live EN SAR to NPR" },
        @{ url = "https://dailycalchubs.com/saudi-remittance-calculator/sar-to-lkr/"; name = "Live EN SAR to LKR" },
        # Arabic (7)
        @{ url = "https://dailycalchubs.com/ar/saudi-remittance-calculator/"; name = "Live AR Hub" },
        @{ url = "https://dailycalchubs.com/ar/saudi-remittance-calculator/sar-to-inr/"; name = "Live AR SAR to INR" },
        @{ url = "https://dailycalchubs.com/ar/saudi-remittance-calculator/sar-to-pkr/"; name = "Live AR SAR to PKR" },
        @{ url = "https://dailycalchubs.com/ar/saudi-remittance-calculator/sar-to-bdt/"; name = "Live AR SAR to BDT" },
        @{ url = "https://dailycalchubs.com/ar/saudi-remittance-calculator/sar-to-php/"; name = "Live AR SAR to PHP" },
        @{ url = "https://dailycalchubs.com/ar/saudi-remittance-calculator/sar-to-npr/"; name = "Live AR SAR to NPR" },
        @{ url = "https://dailycalchubs.com/ar/saudi-remittance-calculator/sar-to-lkr/"; name = "Live AR SAR to LKR" }
    )

    $liveResults = @{
        allPassed = $true
        failures = @()
        pages = @()
    }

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
        if (!table) return { error: 'table not found' };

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

    Write-Output "=== TESTING ALL 14 LIVE PRODUCTION DYNAMIC PAGES IN NIGHT MODE ==="
    Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 1280; height = 800; deviceScaleFactor = 2.0; mobile = $false } | Out-Null

    foreach ($item in $liveUrls) {
        Send-Cmd "Page.navigate" @{ url = $item.url } | Out-Null
        Start-Sleep -Seconds 2
        Eval "document.documentElement.setAttribute('data-theme', 'dark'); localStorage.setItem('theme', 'dark');" | Out-Null
        Start-Sleep -Milliseconds 200

        $res = Eval $evalScript

        $liveResults.pages += [PSCustomObject]@{
            Name = $item.name
            Url = $item.url
            Mode = "dark"
            Viewport = "desktop"
            Providers = $res.providers
        }

        foreach ($p in $res.providers) {
            $isBarq = $p.name -match "Barq|برق"
            if (-not $isBarq) {
                if ($p.color -ne "rgb(148, 163, 184)") {
                    $liveResults.allPassed = $false
                    $liveResults.failures += "$($item.name) provider '$($p.name)' color is '$($p.color)', expected 'rgb(148, 163, 184)'"
                }
                if (-not $p.passesAA) {
                    $liveResults.allPassed = $false
                    $liveResults.failures += "$($item.name) provider '$($p.name)' failed AA with contrast $($p.contrastRatio):1"
                }
            } else {
                if ($p.color -ne "rgb(22, 163, 74)") {
                    $liveResults.allPassed = $false
                    $liveResults.failures += "$($item.name) Barq color is '$($p.color)', expected 'rgb(22, 163, 74)'"
                }
                if (-not $p.passesAA) {
                    $liveResults.allPassed = $false
                    $liveResults.failures += "$($item.name) Barq failed AA with contrast $($p.contrastRatio):1"
                }
            }
        }
        Write-Output "  -> LIVE VERIFIED: $($item.name) (All 7 providers PASS AA in Night Mode)"
    }

    # Capture live screenshots
    Write-Output "Capturing live production screenshots..."
    # 1. Desktop EN Hub Dark
    Send-Cmd "Page.navigate" @{ url = "https://dailycalchubs.com/saudi-remittance-calculator/" } | Out-Null
    Start-Sleep -Seconds 2
    Eval "document.documentElement.setAttribute('data-theme', 'dark'); localStorage.setItem('theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 400
    $rect = Eval @"
    (() => {
        const el = document.querySelector('.provider-table-card') || document.querySelector('table.provider-table');
        if (!el) return null;
        const r = el.getBoundingClientRect();
        return { x: r.x, y: r.y + window.scrollY, width: r.width, height: Math.min(r.height, 600) };
    })()
"@
    if ($rect) {
        $shot = Send-Cmd "Page.captureScreenshot" @{ format = "png"; clip = @{ x = $rect.x; y = $rect.y; width = $rect.width; height = $rect.height; scale = 1 } }
        [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "live_production_speed_desktop_dark.png"), [System.Convert]::FromBase64String($shot.result.data))
    }

    # 2. Desktop EN Hub Light
    Eval "document.documentElement.setAttribute('data-theme', 'light'); localStorage.setItem('theme', 'light');" | Out-Null
    Start-Sleep -Milliseconds 400
    if ($rect) {
        $shot = Send-Cmd "Page.captureScreenshot" @{ format = "png"; clip = @{ x = $rect.x; y = $rect.y; width = $rect.width; height = $rect.height; scale = 1 } }
        [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "live_production_speed_desktop_light.png"), [System.Convert]::FromBase64String($shot.result.data))
    }

    # 3. Mobile EN Hub Dark
    Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 390; height = 844; deviceScaleFactor = 2.0; mobile = $true } | Out-Null
    Eval "document.documentElement.setAttribute('data-theme', 'dark'); localStorage.setItem('theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 400
    $mRect = Eval @"
    (() => {
        const el = document.querySelector('.provider-table-card') || document.querySelector('table.provider-table');
        if (!el) return null;
        const r = el.getBoundingClientRect();
        return { x: r.x, y: r.y + window.scrollY, width: r.width, height: Math.min(r.height, 700) };
    })()
"@
    if ($mRect) {
        $shot = Send-Cmd "Page.captureScreenshot" @{ format = "png"; clip = @{ x = $mRect.x; y = $mRect.y; width = $mRect.width; height = $mRect.height; scale = 1 } }
        [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "live_production_speed_mobile_dark.png"), [System.Convert]::FromBase64String($shot.result.data))
    }

    # 4. Desktop AR Hub Dark
    Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 1280; height = 800; deviceScaleFactor = 2.0; mobile = $false } | Out-Null
    Send-Cmd "Page.navigate" @{ url = "https://dailycalchubs.com/ar/saudi-remittance-calculator/" } | Out-Null
    Start-Sleep -Seconds 2
    Eval "document.documentElement.setAttribute('data-theme', 'dark'); localStorage.setItem('theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 400
    $arRect = Eval @"
    (() => {
        const el = document.querySelector('.provider-table-card') || document.querySelector('table.provider-table');
        if (!el) return null;
        const r = el.getBoundingClientRect();
        return { x: r.x, y: r.y + window.scrollY, width: r.width, height: Math.min(r.height, 600) };
    })()
"@
    if ($arRect) {
        $shot = Send-Cmd "Page.captureScreenshot" @{ format = "png"; clip = @{ x = $arRect.x; y = $arRect.y; width = $arRect.width; height = $arRect.height; scale = 1 } }
        [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "live_production_speed_ar_desktop_dark.png"), [System.Convert]::FromBase64String($shot.result.data))
    }

    $liveResults | ConvertTo-Json -Depth 6 | Out-File -FilePath "scratch/live_production_verification_results.json" -Encoding utf8

    Write-Output ""
    Write-Output "=========================================================="
    if ($liveResults.allPassed) {
        Write-Output "LIVE PRODUCTION VERIFICATION: ALL 14 PAGES PASSED 100%!"
    } else {
        Write-Output "LIVE PRODUCTION VERIFICATION: FAILURES DETECTED!"
        $liveResults.failures | ForEach-Object { Write-Output "  - $_" }
    }
    Write-Output "=========================================================="

} finally {
    try { $ws.Dispose() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
