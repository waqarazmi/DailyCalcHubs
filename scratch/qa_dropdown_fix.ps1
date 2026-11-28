param([int]$HttpPort = 8089, [int]$CdpPort = 9892)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"

# Kill existing processes on ports
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

# Start local HTTP server
$server = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_qa_fix_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 300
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

    [void](Send-Cmd "Page.enable")
    [void](Send-Cmd "DOM.enable")
    [void](Send-Cmd "Runtime.enable")

    function Exec-Js($script) {
        $res = Send-Cmd "Runtime.evaluate" @{
            expression = $script
            returnByValue = $true
            awaitPromise = $true
        }
        if ($res.result.result.value) { return $res.result.result.value }
        if ($res.result.value) { return $res.result.value }
        return $res
    }

    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/ar/saudi-iqama-calculator/" })
    Start-Sleep -Seconds 3

    $qaMetrics = @{}

    # Diagnostic script
    $measureJs = @'
(() => {
    function measureSelect(id) {
        const sel = document.getElementById(id);
        if (!sel) return null;
        const rect = sel.getBoundingClientRect();
        const cs = window.getComputedStyle(sel);
        const group = sel.closest('.calc-input-group');
        const helper = group ? group.querySelector('.iqama-helper-text') : null;
        const helperRect = helper ? helper.getBoundingClientRect() : null;

        const canvas = document.createElement('canvas');
        const ctx = canvas.getContext('2d');
        ctx.font = cs.fontWeight + ' ' + cs.fontSize + ' ' + cs.fontFamily;

        const options = Array.from(sel.options).map((o, idx) => ({
            index: idx,
            value: o.value,
            text: o.text,
            selected: o.selected,
            charCount: o.text.length,
            renderedWidthPx: Math.round(ctx.measureText(o.text).width),
            isUnder230: Math.round(ctx.measureText(o.text).width) <= 230
        }));

        return {
            id: id,
            width: Math.round(rect.width),
            height: Math.round(rect.height),
            top: Math.round(rect.top),
            bottom: Math.round(rect.bottom),
            helperDistance: helperRect ? Math.round(helperRect.top - rect.bottom) : null,
            options: options
        };
    }

    const grid = document.querySelector('.iqama-grid');
    const gridCs = window.getComputedStyle(grid);

    return {
        theme: document.documentElement.getAttribute('data-theme') || 'light',
        gridCols: gridCs.gridTemplateColumns,
        gridGap: gridCs.gap,
        gridWidth: Math.round(grid.getBoundingClientRect().width),
        dropdownA: measureSelect('workerType'),
        dropdownB: measureSelect('maktabCategory')
    };
})()
'@

    # Viewports & Themes QA
    $testMatrix = @(
        @{ Name = "desktop"; Width = 1280; Height = 800; Mobile = $false; Scale = 1 },
        @{ Name = "mobile"; Width = 390; Height = 844; Mobile = $true; Scale = 2 }
    )

    foreach ($vp in $testMatrix) {
        [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{
            width = $vp.Width
            height = $vp.Height
            deviceScaleFactor = $vp.Scale
            mobile = $vp.Mobile
        })
        Start-Sleep -Milliseconds 400

        foreach ($theme in @("light", "dark")) {
            $key = "$($vp.Name)_$theme"
            Write-Host "Running QA for $key..."

            if ($theme -eq "dark") {
                Exec-Js "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
            } else {
                Exec-Js "document.documentElement.removeAttribute('data-theme'); document.documentElement.setAttribute('data-theme', 'light');" | Out-Null
            }
            Start-Sleep -Milliseconds 300

            Exec-Js "document.querySelector('.calc-card').scrollIntoView({block: 'center'});" | Out-Null
            Start-Sleep -Milliseconds 300

            $data = Exec-Js $measureJs
            $qaMetrics[$key] = $data

            # Screenshot
            $ssName = "qa_dropdown_fix_${key}.png"
            $ss = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
            [System.IO.File]::WriteAllBytes((Join-Path $artifactDir $ssName), [System.Convert]::FromBase64String($ss.result.data))
            Write-Host "  Captured $ssName"
        }
    }

    # Functional Calculations QA
    Write-Host "Testing Functional Calculations across all sector/fee combinations..."
    $funcJs = @'
(() => {
    const results = [];
    const wType = document.getElementById('workerType');
    const mCat = document.getElementById('maktabCategory');
    const dur = document.getElementById('iqamaDuration');
    const dep = document.getElementById('dependentCount');
    const mGroup = document.getElementById('maktabAmalGroup');

    function runScenario(name, worker, maktab, months, dependents) {
        wType.value = worker;
        mCat.value = maktab;
        dur.value = months;
        dep.value = dependents;
        calculateHubIqama();

        results.push({
            scenario: name,
            worker: worker,
            maktab: maktab,
            months: months,
            dependents: dependents,
            maktabGroupVisible: mGroup.style.display !== 'none' && mGroup.offsetParent !== null,
            grandTotal: document.getElementById('resGrandTotal').innerText.trim(),
            employerCost: document.getElementById('resEmployerCost').innerText.trim(),
            employeeCost: document.getElementById('resEmployeeCost').innerText.trim(),
            jawazatFee: document.getElementById('resJawazatFee').innerText.trim(),
            maktabFee: document.getElementById('resMaktabFee').innerText.trim()
        });
    }

    // 1. Private + 800 + 12m + 0 dep (Default)
    runScenario("Private 800 (12m, 0 dep)", "private", "800", 12, 0);

    // 2. Private + 700 + 12m + 0 dep
    runScenario("Private 700 (12m, 0 dep)", "private", "700", 12, 0);

    // 3. Domestic + 12m + 0 dep (Exempt)
    runScenario("Domestic (12m, 0 dep)", "domestic", "800", 12, 0);

    // 4. Small Business + 12m + 0 dep (Exempt)
    runScenario("Small Business (12m, 0 dep)", "small_business", "800", 12, 0);

    // 5. Private + 800 + 6m + 2 dep
    runScenario("Private 800 (6m, 2 dep)", "private", "800", 6, 2);

    // 6. Private + 700 + 3m + 1 dep
    runScenario("Private 700 (3m, 1 dep)", "private", "700", 3, 1);

    return results;
})()
'@
    $funcResults = Exec-Js $funcJs
    $qaMetrics["calculations"] = $funcResults

    $resultsJsonPath = Join-Path $artifactDir "qa_dropdown_fix_results.json"
    $qaMetrics | ConvertTo-Json -Depth 8 | Set-Content -Path $resultsJsonPath -Encoding UTF8
    Write-Host "QA results saved to $resultsJsonPath"

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    if ($chromeProcess -and -not $chromeProcess.HasExited) { $chromeProcess.Kill() }
    if ($server -and -not $server.HasExited) { $server.Kill() }
    if (Test-Path $tempProfile) { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue }
}
