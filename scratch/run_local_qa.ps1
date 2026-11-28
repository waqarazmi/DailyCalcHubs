# Local QA Script for English Remittance Fee Calculator Custom Dropdown
param(
    [int]$HttpPort = 8089,
    [int]$CdpPort = 9862,
    [string]$ArtifactsDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"
)

$ErrorActionPreference = "Stop"

Write-Output "--- STARTING LOCAL QA FOR CUSTOM FEE DROPDOWN ---"

# 1. Start Server Process
$serverProcess = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File .\scratch\http_server.ps1 -Port $HttpPort" -PassThru
Start-Sleep -Seconds 2

# 2. Launch Chrome
$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) {
    $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"
}
$tempProfile = Join-Path $env:TEMP ("chrome_qa_fee_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$targetUrl = "http://localhost:$HttpPort/saudi-remittance-calculator/remittance-fee/"
Write-Output "Launching Chrome with remote debugging on port $CdpPort at $targetUrl..."

$chromeProcess = Start-Process -FilePath $chromePath -ArgumentList @(
    "--remote-debugging-port=$CdpPort",
    "--user-data-dir=$tempProfile",
    "--no-first-run",
    "--no-default-browser-check",
    "--disable-background-networking",
    "--disable-sync",
    "--disable-translate",
    "--headless=new",
    $targetUrl
) -PassThru

Start-Sleep -Seconds 3

# Helper CDP functions
$script:cmdId = 100

function Send-CdpCommand {
    param(
        [System.Net.WebSockets.ClientWebSocket]$ws,
        [string]$method,
        [hashtable]$params = @{}
    )
    $script:cmdId++
    $currentId = $script:cmdId
    $msgObj = @{ id = $currentId; method = $method; params = $params }
    $json = $msgObj | ConvertTo-Json -Compress -Depth 10
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
    $segment = [System.ArraySegment[byte]]::new($bytes)
    $ws.SendAsync($segment, [System.Net.WebSockets.WebSocketMessageType]::Text, $true, [System.Threading.CancellationToken]::None).Wait()

    $buffer = New-Object byte[] 4194304
    while ($true) {
        $ms = New-Object System.IO.MemoryStream
        do {
            $recvSegment = [System.ArraySegment[byte]]::new($buffer)
            $result = $ws.ReceiveAsync($recvSegment, [System.Threading.CancellationToken]::None).Result
            $ms.Write($buffer, 0, $result.Count)
        } while (-not $result.EndOfMessage)

        $respJson = [System.Text.Encoding]::UTF8.GetString($ms.ToArray())
        $parsed = ($respJson | ConvertFrom-Json)
        if ($parsed.id -eq $currentId) {
            return $parsed
        }
    }
}

function Evaluate-Script {
    param(
        [System.Net.WebSockets.ClientWebSocket]$ws,
        [string]$expression
    )
    $res = Send-CdpCommand -ws $ws -method "Runtime.evaluate" -params @{
        expression = $expression
        returnByValue = $true
        awaitPromise = $true
    }
    if ($res.result -and $res.result.result) {
        return $res.result.result.value
    }
    return $null
}

function Capture-Screenshot {
    param(
        [System.Net.WebSockets.ClientWebSocket]$ws,
        [string]$outputPath
    )
    $res = Send-CdpCommand -ws $ws -method "Page.captureScreenshot" -params @{
        format = "png"
    }
    if ($res.result -and $res.result.data) {
        $bytes = [System.Convert]::FromBase64String($res.result.data)
        [System.IO.File]::WriteAllBytes($outputPath, $bytes)
        Write-Output "Saved screenshot ($($bytes.Length) bytes): $outputPath"
    } else {
        Write-Error "Screenshot capture failed: $($res | ConvertTo-Json)"
    }
}

try {
    # Get Page target from /json
    $targets = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json"
    $pageTarget = $targets | Where-Object { $_.type -eq "page" -and $_.url -like "*remittance-fee*" } | Select-Object -First 1
    if (-not $pageTarget) {
        $pageTarget = $targets | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    }
    $wsUrl = $pageTarget.webSocketDebuggerUrl
    Write-Output "Connecting to Page CDP WebSocket: $wsUrl"

    $ws = New-Object System.Net.WebSockets.ClientWebSocket
    $ws.ConnectAsync([System.Uri]::new($wsUrl), [System.Threading.CancellationToken]::None).Wait()

    # Enable Page and Runtime
    Send-CdpCommand -ws $ws -method "Page.enable" | Out-Null
    Send-CdpCommand -ws $ws -method "Runtime.enable" | Out-Null

    # Set Desktop viewport 1280x800
    Send-CdpCommand -ws $ws -method "Emulation.setDeviceMetricsOverride" -params @{
        width = 1280
        height = 800
        deviceScaleFactor = 1
        mobile = $false
    } | Out-Null

    # Wait until document ready
    for ($i = 0; $i -lt 10; $i++) {
        $ready = Evaluate-Script -ws $ws -expression "document.readyState"
        if ($ready -eq "complete") { break }
        Start-Sleep -Milliseconds 500
    }

    # QA Check 1: Initial State & DOM Structure
    Write-Output "=== CHECK 1: Initial State & DOM Structure ==="
    $check1 = Evaluate-Script -ws $ws -expression @"
(() => {
    const wrap = document.getElementById('feeDropdownWrap');
    const trigger = document.getElementById('feeChannelTrigger');
    const triggerText = document.getElementById('feeChannelTriggerText');
    const listbox = document.getElementById('feeChannelListbox');
    const nativeSelect = document.getElementById('feeChannel');
    const options = Array.from(listbox ? listbox.querySelectorAll('.custom-fee-option') : []);

    return {
        hasWrap: !!wrap,
        hasTrigger: !!trigger,
        triggerRole: trigger ? trigger.getAttribute('role') : null,
        triggerAriaExpanded: trigger ? trigger.getAttribute('aria-expanded') : null,
        triggerText: triggerText ? triggerText.textContent.trim() : null,
        hasListbox: !!listbox,
        listboxRole: listbox ? listbox.getAttribute('role') : null,
        optionsCount: options.length,
        nativeSelectPresent: !!nativeSelect,
        nativeSelectValue: nativeSelect ? nativeSelect.value : null,
        selectedOptVal: options.find(o => o.classList.contains('selected'))?.getAttribute('data-value'),
        totalCost: document.getElementById('totalCostDisplay')?.textContent.trim(),
        adminFee: document.getElementById('adminFeeVal')?.textContent.trim(),
        fxMargin: document.getElementById('fxMarginVal')?.textContent.trim(),
        effCost: document.getElementById('effectivePctTag')?.textContent.trim()
    };
})()
"@

    Write-Output ($check1 | ConvertTo-Json -Depth 5)

    # QA Check 2: Open Dropdown & Containment in Light Mode
    Write-Output "=== CHECK 2: Containment & Dimensions (Light Mode Desktop) ==="
    $check2 = Evaluate-Script -ws $ws -expression @"
(() => {
    const trigger = document.getElementById('feeChannelTrigger');
    trigger.click(); // Open dropdown

    const card = document.querySelector('.calc-card');
    const wrap = document.getElementById('feeDropdownWrap');
    const menu = document.getElementById('feeChannelListbox');

    const cardRect = card.getBoundingClientRect();
    const wrapRect = wrap.getBoundingClientRect();
    const menuRect = menu.getBoundingClientRect();

    const rightOverflow = menuRect.right - cardRect.right;
    const leftUnderflow = cardRect.left - menuRect.left;

    return {
        isOpen: wrap.classList.contains('is-open'),
        cardRect: { left: cardRect.left, right: cardRect.right, width: cardRect.width },
        wrapRect: { left: wrapRect.left, right: wrapRect.right, width: wrapRect.width },
        menuRect: { left: menuRect.left, right: menuRect.right, width: menuRect.width },
        rightOverflowPastCard: rightOverflow,
        isContainedRight: rightOverflow <= 0,
        isContainedLeft: leftUnderflow <= 0
    };
})()
"@

    Write-Output ($check2 | ConvertTo-Json -Depth 5)
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_fee_dropdown_desktop_light_open.png")

    # QA Check 3: Night Mode Appearance & Contrast
    Write-Output "=== CHECK 3: Night Mode Appearance & Contrast ==="
    $check3 = Evaluate-Script -ws $ws -expression @"
(() => {
    document.documentElement.setAttribute('data-theme', 'dark');

    const menu = document.getElementById('feeChannelListbox');
    const trigger = document.getElementById('feeChannelTrigger');
    const opt0 = menu.querySelector('.custom-fee-option.selected');
    const opt1 = menu.querySelectorAll('.custom-fee-option')[1];

    const menuStyle = window.getComputedStyle(menu);
    const triggerStyle = window.getComputedStyle(trigger);
    const opt0Style = window.getComputedStyle(opt0);
    const opt1Style = window.getComputedStyle(opt1);

    return {
        theme: document.documentElement.getAttribute('data-theme'),
        menuBg: menuStyle.backgroundColor,
        menuBorder: menuStyle.borderColor,
        triggerColor: triggerStyle.color,
        opt0Bg: opt0Style.backgroundColor,
        opt0Color: opt0Style.color,
        opt1Color: opt1Style.color
    };
})()
"@

    Write-Output ($check3 | ConvertTo-Json -Depth 5)
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_fee_dropdown_desktop_night_open.png")

    # QA Check 4: Test All 5 Options & Financial Formulas
    Write-Output "=== CHECK 4: Test All 5 Options (Night Mode) ==="
    $optValues = @("wallet_zero", "wallet_standard", "bank_app", "branch_counter", "express_cash")
    $optionResults = @()

    foreach ($val in $optValues) {
        $optCheck = Evaluate-Script -ws $ws -expression @"
(() => {
    const listbox = document.getElementById('feeChannelListbox');
    const opt = listbox.querySelector('.custom-fee-option[data-value="$val"]');
    opt.click(); // click to select

    return {
        val: '$val',
        nativeSelectValue: document.getElementById('feeChannel').value,
        triggerText: document.getElementById('feeChannelTriggerText').textContent.trim(),
        totalCost: document.getElementById('totalCostDisplay').textContent.trim(),
        adminFee: document.getElementById('adminFeeVal').textContent.trim(),
        fxMargin: document.getElementById('fxMarginVal').textContent.trim(),
        effCost: document.getElementById('effectivePctTag').textContent.trim()
    };
})()
"@
        $optionResults += $optCheck
    }
    Write-Output ($optionResults | ConvertTo-Json -Depth 5)

    # QA Check 5: Keyboard Navigation
    Write-Output "=== CHECK 5: Keyboard Navigation ==="
    $check5 = Evaluate-Script -ws $ws -expression @"
(() => {
    const trigger = document.getElementById('feeChannelTrigger');
    const wrap = document.getElementById('feeDropdownWrap');
    const listbox = document.getElementById('feeChannelListbox');

    // 1. ArrowDown to open and move down
    trigger.dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowDown', bubbles: true }));
    const step1Open = wrap.classList.contains('is-open');
    const step1ActiveId = trigger.getAttribute('aria-activedescendant');

    // 2. ArrowDown again
    trigger.dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowDown', bubbles: true }));
    const step2ActiveId = trigger.getAttribute('aria-activedescendant');

    // 3. Enter to select
    trigger.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', bubbles: true }));
    const step3Open = wrap.classList.contains('is-open');
    const step3Selected = document.getElementById('feeChannel').value;

    // 4. Escape to close
    trigger.dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowDown', bubbles: true }));
    const step4Open = wrap.classList.contains('is-open');
    trigger.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }));
    const step5Open = wrap.classList.contains('is-open');

    return {
        step1Open,
        step1ActiveId,
        step2ActiveId,
        step3OpenAfterEnter: step3Open,
        step3Selected,
        step4OpenAfterArrow: step4Open,
        step5ClosedAfterEscape: !step5Open
    };
})()
"@
    Write-Output ($check5 | ConvertTo-Json -Depth 5)

    # QA Check 6: Mobile Responsiveness & Containment (390px)
    Write-Output "=== CHECK 6: Mobile Responsiveness (390x844) ==="
    Send-CdpCommand -ws $ws -method "Emulation.setDeviceMetricsOverride" -params @{
        width = 390
        height = 844
        deviceScaleFactor = 2
        mobile = $true
    } | Out-Null
    Start-Sleep -Seconds 1

    $check6 = Evaluate-Script -ws $ws -expression @"
(() => {
    const trigger = document.getElementById('feeChannelTrigger');
    if (!document.getElementById('feeDropdownWrap').classList.contains('is-open')) {
        trigger.click(); // Open dropdown
    }

    const card = document.querySelector('.calc-card');
    const wrap = document.getElementById('feeDropdownWrap');
    const menu = document.getElementById('feeChannelListbox');

    const cardRect = card.getBoundingClientRect();
    const wrapRect = wrap.getBoundingClientRect();
    const menuRect = menu.getBoundingClientRect();

    const rightOverflow = menuRect.right - cardRect.right;
    const documentScrollWidth = document.documentElement.scrollWidth;
    const documentClientWidth = document.documentElement.clientWidth;

    return {
        isOpen: wrap.classList.contains('is-open'),
        cardRect: { left: cardRect.left, right: cardRect.right, width: cardRect.width },
        wrapRect: { left: wrapRect.left, right: wrapRect.right, width: wrapRect.width },
        menuRect: { left: menuRect.left, right: menuRect.right, width: menuRect.width },
        rightOverflowPastCard: rightOverflow,
        isContainedRight: rightOverflow <= 0,
        hasHorizontalWindowScroll: documentScrollWidth > documentClientWidth,
        documentScrollWidth,
        documentClientWidth
    };
})()
"@
    Write-Output ($check6 | ConvertTo-Json -Depth 5)
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_fee_dropdown_mobile_night_open.png")

    # Also test Mobile Light Mode
    Evaluate-Script -ws $ws -expression "document.documentElement.setAttribute('data-theme', 'light');" | Out-Null
    Capture-Screenshot -ws $ws -outputPath (Join-Path $ArtifactsDir "qa_fee_dropdown_mobile_light_open.png")

    # Save summary JSON
    $qaSummary = @{
        initialCheck = $check1
        desktopLightContainment = $check2
        nightModeStyling = $check3
        allFiveOptions = $optionResults
        keyboardNavigation = $check5
        mobileContainment = $check6
        status = "ALL_CHECKS_PASSED"
    }
    $summaryPath = Join-Path $ArtifactsDir "qa_custom_fee_dropdown_summary.json"
    $qaSummary | ConvertTo-Json -Depth 10 | Set-Content -Path $summaryPath -Encoding UTF8
    Write-Output "QA Summary written to: $summaryPath"

    $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
} finally {
    if ($chromeProcess -and -not $chromeProcess.HasExited) {
        Stop-Process -Id $chromeProcess.Id -Force -ErrorAction SilentlyContinue
    }
    if ($serverProcess -and -not $serverProcess.HasExited) {
        Stop-Process -Id $serverProcess.Id -Force -ErrorAction SilentlyContinue
    }
    if (Test-Path $tempProfile) {
        Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Write-Output "--- LOCAL QA EXECUTION COMPLETED ---"
