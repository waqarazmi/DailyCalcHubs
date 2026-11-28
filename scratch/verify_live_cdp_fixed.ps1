param([int]$CdpPort = 9893)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"

# Kill any lingering debug chrome
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_live_qa_" + [System.Guid]::NewGuid().ToString("N"))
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

    function Navigate-And-Wait($url) {
        $res = Send-Cmd "Page.navigate" @{ url = $url }
        Start-Sleep -Seconds 3
        for ($i = 0; $i -lt 10; $i++) {
            $state = Exec-Js "document.readyState"
            if ($state -eq "complete") { break }
            Start-Sleep -Milliseconds 500
        }
        Start-Sleep -Milliseconds 500
    }

    [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 1280; height = 900; deviceScaleFactor = 1; mobile = $false })

    $results = @{}

    # 1. EN Privacy Policy
    Write-Host "Verifying Live EN Privacy Policy..."
    Navigate-And-Wait "https://dailycalchubs.com/privacy-policy/?cb=$([System.Guid]::NewGuid().ToString())"
    
    $jsEnPriv = @'
(() => {
    const h2List = Array.from(document.querySelectorAll('h2'));
    const h2 = h2List.find(h => h.textContent.includes('Affiliate Partnerships') || h.textContent.includes('6.'));
    if (!h2) return { error: 'h2 not found' };
    h2.scrollIntoView({ block: 'center' });
    
    const parent = h2.parentElement;
    const cuelinksLink = parent.querySelector('a[href*="cuelinks.com/privacy"]');
    const mmtLink = parent.querySelector('a[href*="makemytrip"]');
    const emtLink = parent.querySelector('a[href*="easemytrip"]');
    const text = parent.innerText;
    
    return {
        h2Text: h2.innerText,
        hasCuelinksLink: !!cuelinksLink,
        cuelinksHref: cuelinksLink ? cuelinksLink.href : null,
        cuelinksTarget: cuelinksLink ? cuelinksLink.target : null,
        cuelinksRel: cuelinksLink ? cuelinksLink.rel : null,
        hasMmtLink: !!mmtLink,
        hasEmtLink: !!emtLink,
        hasNoAdditionalFee: text.includes('No Additional Fee:'),
        hasOldZeroSurcharge: text.includes('Zero Surcharge'),
        hasOldIdenticalRates: text.includes('identical to direct provider rates')
    };
})()
'@
    $resEnPriv = Exec-Js $jsEnPriv
    $results["privacy_en"] = $resEnPriv
    Start-Sleep -Milliseconds 500
    $ss = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "live_prod_final_privacy_en.png"), [System.Convert]::FromBase64String($ss.result.data))
    Write-Host "Captured live_prod_final_privacy_en.png"

    # 2. AR Privacy Policy
    Write-Host "Verifying Live AR Privacy Policy..."
    Navigate-And-Wait "https://dailycalchubs.com/ar/privacy-policy/?cb=$([System.Guid]::NewGuid().ToString())"
    $jsArPriv = @'
(() => {
    const h2List = Array.from(document.querySelectorAll('h2'));
    const h2 = h2List.find(h => h.textContent.includes('6.') || h.textContent.includes('شراكات التسويق'));
    if (!h2) return { error: 'h2 not found' };
    h2.scrollIntoView({ block: 'center' });
    
    const parent = h2.parentElement;
    const cuelinksLink = parent.querySelector('a[href*="cuelinks.com/privacy"]');
    const mmtLink = parent.querySelector('a[href*="makemytrip"]');
    const emtLink = parent.querySelector('a[href*="easemytrip"]');
    const text = parent.innerText;
    
    return {
        h2Text: h2.innerText,
        hasCuelinksLink: !!cuelinksLink,
        cuelinksHref: cuelinksLink ? cuelinksLink.href : null,
        cuelinksTarget: cuelinksLink ? cuelinksLink.target : null,
        cuelinksRel: cuelinksLink ? cuelinksLink.rel : null,
        hasMmtLink: !!mmtLink,
        hasEmtLink: !!emtLink,
        hasNoAdditionalFee: text.includes('انعدام الرسوم الإضافية:'),
        hasOldZeroSurcharge: text.includes('العمولة دون تكلفة إضافية'),
        hasOldIdenticalRates: text.includes('فالأسعار التي تحصل عليها هي ذاتها')
    };
})()
'@
    $resArPriv = Exec-Js $jsArPriv
    $results["privacy_ar"] = $resArPriv
    Start-Sleep -Milliseconds 500
    $ss = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "live_prod_final_privacy_ar.png"), [System.Convert]::FromBase64String($ss.result.data))
    Write-Host "Captured live_prod_final_privacy_ar.png"

    # 3. EN Disclaimer
    Write-Host "Verifying Live EN Disclaimer..."
    Navigate-And-Wait "https://dailycalchubs.com/disclaimer/?cb=$([System.Guid]::NewGuid().ToString())"
    $jsEnDisc = @'
(() => {
    const h2List = Array.from(document.querySelectorAll('h2'));
    const h2 = h2List.find(h => h.textContent.includes('Travel Tools') || h.textContent.includes('7.'));
    if (!h2) return { error: 'h2 not found' };
    h2.scrollIntoView({ block: 'center' });
    
    const parent = h2.parentElement;
    const cuelinksLink = parent.querySelector('a[href*="cuelinks"]');
    const mmtLink = parent.querySelector('a[href*="makemytrip"]');
    const emtLink = parent.querySelector('a[href*="easemytrip"]');
    const text = parent.innerText;
    
    return {
        h2Text: h2.innerText,
        hasCuelinksLink: !!cuelinksLink,
        hasMmtLink: !!mmtLink,
        hasEmtLink: !!emtLink,
        hasNoAdditionalFee: text.includes('No Additional Fee:'),
        hasOldNoSurcharges: text.includes('No Surcharges:'),
        hasOldIdenticalRates: text.includes('identical to direct provider rates')
    };
})()
'@
    $resEnDisc = Exec-Js $jsEnDisc
    $results["disclaimer_en"] = $resEnDisc
    Start-Sleep -Milliseconds 500
    $ss = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "live_prod_final_disclaimer_en.png"), [System.Convert]::FromBase64String($ss.result.data))
    Write-Host "Captured live_prod_final_disclaimer_en.png"

    # 4. AR Disclaimer
    Write-Host "Verifying Live AR Disclaimer..."
    Navigate-And-Wait "https://dailycalchubs.com/ar/disclaimer/?cb=$([System.Guid]::NewGuid().ToString())"
    $jsArDisc = @'
(() => {
    const h2List = Array.from(document.querySelectorAll('h2'));
    const h2 = h2List.find(h => h.textContent.includes('7.') || h.textContent.includes('أدوات السفر'));
    if (!h2) return { error: 'h2 not found' };
    h2.scrollIntoView({ block: 'center' });
    
    const parent = h2.parentElement;
    const cuelinksLink = parent.querySelector('a[href*="cuelinks"]');
    const mmtLink = parent.querySelector('a[href*="makemytrip"]');
    const emtLink = parent.querySelector('a[href*="easemytrip"]');
    const text = parent.innerText;
    
    return {
        h2Text: h2.innerText,
        hasCuelinksLink: !!cuelinksLink,
        hasMmtLink: !!mmtLink,
        hasEmtLink: !!emtLink,
        hasNoAdditionalFee: text.includes('انعدام الرسوم الإضافية:'),
        hasOldNoCost: text.includes('انعدام التكلفة الإضافية'),
        hasOldIdenticalRates: text.includes('فالأسعار المعروضة مطابقة')
    };
})()
'@
    $resArDisc = Exec-Js $jsArDisc
    $results["disclaimer_ar"] = $resArDisc
    Start-Sleep -Milliseconds 500
    $ss = Send-Cmd "Page.captureScreenshot" @{ format = "png" }
    [System.IO.File]::WriteAllBytes((Join-Path $artifactDir "live_prod_final_disclaimer_ar.png"), [System.Convert]::FromBase64String($ss.result.data))
    Write-Host "Captured live_prod_final_disclaimer_ar.png"

    $resultsJsonPath = Join-Path $artifactDir "live_production_final_legal_results.json"
    $results | ConvertTo-Json -Depth 5 | Set-Content -Path $resultsJsonPath -Encoding UTF8
    Write-Host "Saved verified results to $resultsJsonPath"

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    if ($chromeProcess -and -not $chromeProcess.HasExited) {
        $chromeProcess.Kill()
    }
    if ($tempProfile -and (Test-Path $tempProfile)) {
        Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue
    }
}
