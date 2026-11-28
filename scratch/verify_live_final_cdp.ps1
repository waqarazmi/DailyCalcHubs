param([int]$CdpPort = 9892)
$ErrorActionPreference = "Stop"

$artifactDir = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52"

# Stop any lingering chrome debug processes
try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_live_final_" + [System.Guid]::NewGuid().ToString("N"))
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
        # Wait for page load
        for ($i = 0; $i -lt 10; $i++) {
            $state = Exec-Js "document.readyState"
            if ($state -eq "complete") { break }
            Start-Sleep -Milliseconds 500
        }
        Start-Sleep -Milliseconds 500
    }

    function Capture-Section-Screenshot($selector, $outPath) {
        # Scroll element into view
        Exec-Js "document.querySelector('$selector').scrollIntoView({block: 'center', inline: 'center'});"
        Start-Sleep -Milliseconds 500
        
        $box = Exec-Js "(() => {
            const el = document.querySelector('$selector');
            if (!el) return null;
            const r = el.getBoundingClientRect();
            return { x: Math.max(0, r.left), y: Math.max(0, r.top), width: r.width, height: r.height };
        })()"
        
        $ssParams = @{ format = "png" }
        if ($box -and $box.width -gt 0 -and $box.height -gt 0) {
            $ssParams.clip = @{
                x = [double]$box.x
                y = [double]$box.y
                width = [double]$box.width
                height = [double]$box.height
                scale = 1.0
            }
        }
        $ss = Send-Cmd "Page.captureScreenshot" $ssParams
        if ($ss.result.data) {
            [System.IO.File]::WriteAllBytes($outPath, [System.Convert]::FromBase64String($ss.result.data))
            Write-Host "Saved screenshot to $outPath"
        }
    }

    $results = @{}

    # 1. EN Privacy Policy
    Write-Host "Testing Live EN Privacy Policy..."
    Navigate-And-Wait "https://dailycalchubs.com/privacy-policy/?cb=$([System.Guid]::NewGuid().ToString())"
    [void](Send-Cmd "Emulation.setDeviceMetricsOverride" @{ width = 1280; height = 900; deviceScaleFactor = 1; mobile = $false })
    
    $enPrivData = Exec-Js "(() => {
        const h2 = Array.from(document.querySelectorAll('h2')).find(h => h.textContent.includes('Affiliate Partnerships'));
        const section = h2 ? h2.nextElementSibling : null;
        const ul = section ? section.nextElementSibling : null;
        const cuelinksLink = h2 ? h2.parentElement.querySelector('a[href*=\"cuelinks.com/privacy\"]') : null;
        const mmtLink = h2 ? h2.parentElement.querySelector('a[href*=\"makemytrip\"]') : null;
        const emtLink = h2 ? h2.parentElement.querySelector('a[href*=\"easemytrip\"]') : null;
        const textContent = h2 ? (h2.parentElement.innerText || '') : '';
        
        return {
            h2Text: h2 ? h2.innerText : null,
            hasCuelinksLink: !!cuelinksLink,
            cuelinksHref: cuelinksLink ? cuelinksLink.href : null,
            cuelinksTarget: cuelinksLink ? cuelinksLink.target : null,
            cuelinksRel: cuelinksLink ? cuelinksLink.rel : null,
            cuelinksText: cuelinksLink ? cuelinksLink.innerText : null,
            hasMmtLink: !!mmtLink,
            hasEmtLink: !!emtLink,
            hasNoAdditionalFee: textContent.includes('No Additional Fee:'),
            hasOldZeroSurcharge: textContent.includes('Zero Surcharge'),
            hasOldIdenticalGuarantee: textContent.includes('identical to direct provider rates')
        };
    })()"
    $results["privacy_en"] = $enPrivData
    Capture-Section-Screenshot "h2:nth-of-type(6)" (Join-Path $artifactDir "live_prod_final_privacy_en.png")

    # 2. AR Privacy Policy
    Write-Host "Testing Live AR Privacy Policy..."
    Navigate-And-Wait "https://dailycalchubs.com/ar/privacy-policy/?cb=$([System.Guid]::NewGuid().ToString())"
    $arPrivData = Exec-Js "(() => {
        const h2 = Array.from(document.querySelectorAll('h2')).find(h => h.textContent.includes('6.'));
        const cuelinksLink = h2 ? h2.parentElement.querySelector('a[href*=\"cuelinks.com/privacy\"]') : null;
        const mmtLink = h2 ? h2.parentElement.querySelector('a[href*=\"makemytrip\"]') : null;
        const emtLink = h2 ? h2.parentElement.querySelector('a[href*=\"easemytrip\"]') : null;
        const textContent = h2 ? (h2.parentElement.innerText || '') : '';
        
        return {
            h2Text: h2 ? h2.innerText : null,
            hasCuelinksLink: !!cuelinksLink,
            cuelinksHref: cuelinksLink ? cuelinksLink.href : null,
            cuelinksTarget: cuelinksLink ? cuelinksLink.target : null,
            cuelinksRel: cuelinksLink ? cuelinksLink.rel : null,
            cuelinksText: cuelinksLink ? cuelinksLink.innerText : null,
            hasMmtLink: !!mmtLink,
            hasEmtLink: !!emtLink,
            hasNoAdditionalFee: textContent.includes('\u0627\u0646\u0639\u062f\u0627\u0645 \u0627\u0644\u0631\u0633\u0648\u0645 \u0627\u0644\u0625\u0636\u0627\u0641\u064a\u0629:'),
            hasOldZeroSurcharge: textContent.includes('\u0627\u0644\u0639\u0645\u0648\u0644\u0629 \u062f\u0648\u0646 \u062a\u0643\u0644\u0641\u0629'),
            hasOldIdenticalGuarantee: textContent.includes('\u0641\u0627\u0644\u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u062a\u064a \u062a\u062d\u0635\u0644 \u0639\u0644\u064a\u0647\u0627 \u0647\u064a \u0630\u0627\u062a\u0647\u0627')
        };
    })()"
    $results["privacy_ar"] = $arPrivData
    Capture-Section-Screenshot "h2:nth-of-type(6)" (Join-Path $artifactDir "live_prod_final_privacy_ar.png")

    # 3. EN Disclaimer
    Write-Host "Testing Live EN Disclaimer..."
    Navigate-And-Wait "https://dailycalchubs.com/disclaimer/?cb=$([System.Guid]::NewGuid().ToString())"
    $enDiscData = Exec-Js "(() => {
        const h2 = Array.from(document.querySelectorAll('h2')).find(h => h.textContent.includes('Travel Tools'));
        const cuelinksLink = h2 ? h2.parentElement.querySelector('a[href*=\"cuelinks\"]') : null;
        const mmtLink = h2 ? h2.parentElement.querySelector('a[href*=\"makemytrip\"]') : null;
        const emtLink = h2 ? h2.parentElement.querySelector('a[href*=\"easemytrip\"]') : null;
        const textContent = h2 ? (h2.parentElement.innerText || '') : '';
        
        return {
            h2Text: h2 ? h2.innerText : null,
            hasCuelinksLink: !!cuelinksLink,
            hasMmtLink: !!mmtLink,
            hasEmtLink: !!emtLink,
            hasNoAdditionalFee: textContent.includes('No Additional Fee:'),
            hasOldNoSurcharges: textContent.includes('No Surcharges:'),
            hasOldIdenticalGuarantee: textContent.includes('identical to direct provider rates')
        };
    })()"
    $results["disclaimer_en"] = $enDiscData
    Capture-Section-Screenshot "h2:nth-of-type(7)" (Join-Path $artifactDir "live_prod_final_disclaimer_en.png")

    # 4. AR Disclaimer
    Write-Host "Testing Live AR Disclaimer..."
    Navigate-And-Wait "https://dailycalchubs.com/ar/disclaimer/?cb=$([System.Guid]::NewGuid().ToString())"
    $arDiscData = Exec-Js "(() => {
        const h2 = Array.from(document.querySelectorAll('h2')).find(h => h.textContent.includes('7.'));
        const cuelinksLink = h2 ? h2.parentElement.querySelector('a[href*=\"cuelinks\"]') : null;
        const mmtLink = h2 ? h2.parentElement.querySelector('a[href*=\"makemytrip\"]') : null;
        const emtLink = h2 ? h2.parentElement.querySelector('a[href*=\"easemytrip\"]') : null;
        const textContent = h2 ? (h2.parentElement.innerText || '') : '';
        
        return {
            h2Text: h2 ? h2.innerText : null,
            hasCuelinksLink: !!cuelinksLink,
            hasMmtLink: !!mmtLink,
            hasEmtLink: !!emtLink,
            hasNoAdditionalFee: textContent.includes('\u0627\u0646\u0639\u062f\u0627\u0645 \u0627\u0644\u0631\u0633\u0648\u0645 \u0627\u0644\u0625\u0636\u0627\u0641\u064a\u0629:'),
            hasOldNoCost: textContent.includes('\u0627\u0646\u0639\u062f\u0627\u0645 \u0627\u0644\u062a\u0643\u0644\u0641\u0629'),
            hasOldIdenticalGuarantee: textContent.includes('\u0641\u0627\u0644\u0623\u0633\u0639\u0627\u0631 \u0627\u0644\u0645\u0639\u0631\u0648\u0636\u0629 \u0645\u0637\u0627\u0628\u0642\u0629')
        };
    })()"
    $results["disclaimer_ar"] = $arDiscData
    Capture-Section-Screenshot "h2:nth-of-type(7)" (Join-Path $artifactDir "live_prod_final_disclaimer_ar.png")

    $resultsJsonPath = Join-Path $artifactDir "live_production_final_legal_results.json"
    $results | ConvertTo-Json -Depth 5 | Set-Content -Path $resultsJsonPath -Encoding UTF8
    Write-Host "Results saved to $resultsJsonPath"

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
