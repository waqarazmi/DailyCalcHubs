param([int]$HttpPort = 8089, [int]$CdpPort = 9889)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"

# Stop existing processes
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

# Start local HTTP server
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

    $cmdId = 100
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
    [void](Send-Cmd "CSS.enable")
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

    $qaResults = @{}

    # =========================================================================
    # Test 1: English Group Expense Splitter — Night Mode & Light Mode (Desktop & Mobile)
    # =========================================================================
    Write-Host "QA Test 1: English Group Expense Splitter..."
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/travel-booking-calculator/" })
    Start-Sleep -Seconds 2

    # Switch to split tab
    Exec-Js "switchTravelTab('split');" | Out-Null
    Start-Sleep -Milliseconds 400

    $qaExtractScript = @'
(() => {
    function parseRgb(colorStr) {
        if (!colorStr) return [0, 0, 0];
        const match = colorStr.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)/);
        if (match) return [parseInt(match[1]), parseInt(match[2]), parseInt(match[3])];
        return [0, 0, 0];
    }
    function luminance(rgb) {
        const a = rgb.map(v => {
            v /= 255;
            return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        });
        return a[0] * 0.2126 + a[1] * 0.7152 + a[2] * 0.0722;
    }
    function contrastRatio(rgb1, rgb2) {
        const lum1 = luminance(rgb1);
        const lum2 = luminance(rgb2);
        return (Math.max(lum1, lum2) + 0.05) / (Math.min(lum1, lum2) + 0.05);
    }
    const chips = Array.from(document.querySelectorAll('#tabContentSplit button.mini-chip-btn'));
    return chips.map((btn, idx) => {
        const cs = window.getComputedStyle(btn);
        const textRgb = parseRgb(cs.color);
        const bgRgb = parseRgb(cs.backgroundColor);
        const cr = parseFloat(contrastRatio(textRgb, bgRgb).toFixed(2));
        return {
            index: idx + 1,
            text: btn.innerText.trim(),
            color: cs.color,
            backgroundColor: cs.backgroundColor,
            borderColor: cs.borderColor,
            fontSize: cs.fontSize,
            fontWeight: cs.fontWeight,
            padding: cs.padding,
            borderRadius: cs.borderRadius,
            contrast: cr,
            passAa: cr >= 4.5
        };
    });
})()
'@

    # 1A. Dark Mode Desktop
    Exec-Js "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
    [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 1280; height = 800; deviceScaleFactor = 1; mobile = $false })
    Start-Sleep -Milliseconds 300
    $enDarkDesktop = Exec-Js $qaExtractScript
    $qaResults["en_dark_desktop"] = $enDarkDesktop

    # Screenshot EN Dark Desktop
    Exec-Js "document.getElementById('tabContentSplit').scrollIntoView({block: 'center'});" | Out-Null
    Start-Sleep -Milliseconds 300
    $ssDarkDesk = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_en_split_dark_desktop.png"), [System.Convert]::FromBase64String($ssDarkDesk.result.data))

    # 1B. Dark Mode Mobile
    [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 390; height = 844; deviceScaleFactor = 2; mobile = $true })
    Start-Sleep -Milliseconds 300
    $enDarkMobile = Exec-Js $qaExtractScript
    $qaResults["en_dark_mobile"] = $enDarkMobile

    # Screenshot EN Dark Mobile
    Exec-Js "document.getElementById('tabContentSplit').scrollIntoView({block: 'center'});" | Out-Null
    Start-Sleep -Milliseconds 300
    $ssDarkMob = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_en_split_dark_mobile.png"), [System.Convert]::FromBase64String($ssDarkMob.result.data))

    # 1C. Light Mode Desktop (Preservation check)
    Exec-Js "document.documentElement.removeAttribute('data-theme'); document.documentElement.setAttribute('data-theme', 'light');" | Out-Null
    [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 1280; height = 800; deviceScaleFactor = 1; mobile = $false })
    Start-Sleep -Milliseconds 300
    $enLightDesktop = Exec-Js $qaExtractScript
    $qaResults["en_light_desktop"] = $enLightDesktop

    # Screenshot EN Light Desktop
    Exec-Js "document.getElementById('tabContentSplit').scrollIntoView({block: 'center'});" | Out-Null
    Start-Sleep -Milliseconds 300
    $ssLightDesk = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "qa_en_split_light_desktop.png"), [System.Convert]::FromBase64String($ssLightDesk.result.data))

    # =========================================================================
    # Test 2: Functional Preset Interactions & Calculations
    # =========================================================================
    Write-Host "QA Test 2: Functional Preset Interactions & Calculations..."
    Exec-Js "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null

    $interactionTest = Exec-Js @'
(() => {
    const results = [];
    const billInput = document.getElementById('hubSplitTotalBill');
    const peopleInput = document.getElementById('hubSplitPeople');
    const resultVal = document.getElementById('resHubPerPersonSplit');
    const grandTotal = document.getElementById('resHubSplitGrandTotal');

    // Test Bill Presets
    const billPresets = [1500, 3000, 6000, 12000];
    const billChips = Array.from(document.querySelectorAll('#tabContentSplit .mini-chips-row:first-of-type button.mini-chip-btn'));
    
    billChips.forEach((btn, i) => {
        btn.click();
        results.push({
            type: 'bill_preset',
            presetVal: billPresets[i],
            actualInputVal: parseInt(billInput.value),
            success: parseInt(billInput.value) === billPresets[i],
            grandTotalText: grandTotal.innerText.trim(),
            perPersonText: resultVal.innerText.trim()
        });
    });

    // Test People Presets
    const peoplePresets = [2, 3, 4, 6];
    const peopleChips = Array.from(document.querySelectorAll('#tabContentSplit .mini-chips-row:nth-of-type(2) button.mini-chip-btn'));
    
    // Set bill to 6000 first
    setHubSplitBill(6000);
    peopleChips.forEach((btn, i) => {
        btn.click();
        const expectedPerPerson = (6000 / peoplePresets[i]).toLocaleString('en-US') + ' SAR';
        results.push({
            type: 'people_preset',
            presetVal: peoplePresets[i],
            actualInputVal: parseInt(peopleInput.value),
            success: parseInt(peopleInput.value) === peoplePresets[i],
            perPersonText: resultVal.innerText.trim(),
            mathCorrect: resultVal.innerText.trim() === expectedPerPerson
        });
    });

    return results;
})()
'@
    $qaResults["functional_interaction"] = $interactionTest

    # =========================================================================
    # Test 3: Vacation Budget Estimator (Tab 1) Regression Check
    # =========================================================================
    Write-Host "QA Test 3: Vacation Budget Estimator (Tab 1) Regression..."
    Exec-Js "switchTravelTab('trip');" | Out-Null
    Start-Sleep -Milliseconds 300

    $tab1Check = Exec-Js @'
(() => {
    function parseRgb(colorStr) {
        if (!colorStr) return [0, 0, 0];
        const match = colorStr.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)/);
        if (match) return [parseInt(match[1]), parseInt(match[2]), parseInt(match[3])];
        return [0, 0, 0];
    }
    function luminance(rgb) {
        const a = rgb.map(v => {
            v /= 255;
            return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        });
        return a[0] * 0.2126 + a[1] * 0.7152 + a[2] * 0.0722;
    }
    function contrastRatio(rgb1, rgb2) {
        const lum1 = luminance(rgb1);
        const lum2 = luminance(rgb2);
        return (Math.max(lum1, lum2) + 0.05) / (Math.min(lum1, lum2) + 0.05);
    }
    const chips = Array.from(document.querySelectorAll('#tabContentTrip button.mini-chip-btn'));
    return chips.map((btn, idx) => {
        const cs = window.getComputedStyle(btn);
        const textRgb = parseRgb(cs.color);
        const bgRgb = parseRgb(cs.backgroundColor);
        return {
            index: idx + 1,
            text: btn.innerText.trim(),
            color: cs.color,
            backgroundColor: cs.backgroundColor,
            borderColor: cs.borderColor,
            contrast: parseFloat(contrastRatio(textRgb, bgRgb).toFixed(2))
        };
    });
})()
'@
    $qaResults["vacation_estimator_regression"] = $tab1Check

    # =========================================================================
    # Test 4: Arabic Page Regression Check
    # =========================================================================
    Write-Host "QA Test 4: Arabic Page Regression..."
    [void](Send-Cmd "Page.navigate" @{ url = "http://localhost:$HttpPort/ar/travel-booking-calculator/" })
    Start-Sleep -Seconds 2

    Exec-Js "switchTravelTab('split');" | Out-Null
    Exec-Js "document.documentElement.setAttribute('data-theme', 'dark');" | Out-Null
    Start-Sleep -Milliseconds 300

    $arCheck = Exec-Js @'
(() => {
    function parseRgb(colorStr) {
        if (!colorStr) return [0, 0, 0];
        const match = colorStr.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)/);
        if (match) return [parseInt(match[1]), parseInt(match[2]), parseInt(match[3])];
        return [0, 0, 0];
    }
    function luminance(rgb) {
        const a = rgb.map(v => {
            v /= 255;
            return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        });
        return a[0] * 0.2126 + a[1] * 0.7152 + a[2] * 0.0722;
    }
    function contrastRatio(rgb1, rgb2) {
        const lum1 = luminance(rgb1);
        const lum2 = luminance(rgb2);
        return (Math.max(lum1, lum2) + 0.05) / (Math.min(lum1, lum2) + 0.05);
    }
    const chips = Array.from(document.querySelectorAll('#tabContentSplit button.amount-chip-btn'));
    return chips.map((btn, idx) => {
        const cs = window.getComputedStyle(btn);
        const textRgb = parseRgb(cs.color);
        const bgRgb = parseRgb(cs.backgroundColor);
        return {
            index: idx + 1,
            text: btn.innerText.trim(),
            color: cs.color,
            backgroundColor: cs.backgroundColor,
            borderColor: cs.borderColor,
            contrast: parseFloat(contrastRatio(textRgb, bgRgb).toFixed(2))
        };
    });
})()
'@
    $qaResults["arabic_regression"] = $arCheck

    # Save complete QA results
    $qaJsonPath = Join-Path $artifactDir "qa_suite_results.json"
    $qaResults | ConvertTo-Json -Depth 6 | Set-Content -Path $qaJsonPath -Encoding UTF8
    Write-Host "QA Suite finished cleanly. Results written to $qaJsonPath"

} finally {
    try {
        if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
            $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait(2000)
        }
    } catch {}
    if ($chromeProcess -and -not $chromeProcess.HasExited) { $chromeProcess.Kill() }
    if ($server -and -not $server.HasExited) { $server.Kill() }
    if (Test-Path $tempProfile) { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue }
}
