param([int]$port = 16556, [int]$cdpPort = 19556)

$root = (Get-Location).Path
$results = @{
    timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:sszzz")
    check1_timing = @{}
    network_pings = @()
}

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " CHECK 1: GA4 FIRST-LOAD CONSENT TIMING & NETWORK TEST" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

# Start Local Test Server
$serverScript = @"
param([int]`$port = $port)
`$root = "$root"
`$listener = [System.Net.HttpListener]::new()
`$listener.Prefixes.Add("http://localhost:`$port/")
`$listener.Start()

`$currentSimGeo = "XX"

while (`$listener.IsListening) {
    try {
        `$context = `$listener.GetContext()
    } catch {
        break
    }
    `$req = `$context.Request
    `$res = `$context.Response

    if (`$req.Url.AbsolutePath -eq "/quit") {
        `$b = [System.Text.Encoding]::UTF8.GetBytes("Bye")
        `$res.ContentLength64 = `$b.Length
        `$res.OutputStream.Write(`$b, 0, `$b.Length)
        `$res.OutputStream.Close()
        break
    }

    if (`$req.Url.AbsolutePath -eq "/set-geo") {
        `$g = `$req.QueryString["geo"]
        if (`$g) { `$currentSimGeo = `$g }
        `$b = [System.Text.Encoding]::UTF8.GetBytes("Geo set to `$currentSimGeo")
        `$res.ContentLength64 = `$b.Length
        `$res.OutputStream.Write(`$b, 0, `$b.Length)
        `$res.OutputStream.Close()
        continue
    }

    if (`$req.Url.AbsolutePath -eq "/api/geo") {
        `$res.ContentType = "application/json; charset=utf-8"
        `$res.Headers.Add("Cache-Control", "private, no-cache, no-store, must-revalidate")
        `$res.Headers.Add("Access-Control-Allow-Origin", `$req.Url.GetLeftPart([System.UriPartial]::Authority))
        `$json = '{"country":"' + `$currentSimGeo + '"}'
        `$b = [System.Text.Encoding]::UTF8.GetBytes(`$json)
        `$res.ContentLength64 = `$b.Length
        `$res.OutputStream.Write(`$b, 0, `$b.Length)
        `$res.OutputStream.Close()
        continue
    }

    `$urlPath = `$req.Url.AbsolutePath
    if (`$urlPath.EndsWith("/")) {
        `$filePath = Join-Path `$root (`$urlPath.TrimStart('/') + "index.html")
    } else {
        `$filePath = Join-Path `$root `$urlPath.TrimStart('/')
        if (-not (Test-Path `$filePath) -and (Test-Path (Join-Path `$filePath "index.html"))) {
            `$filePath = Join-Path `$filePath "index.html"
        }
    }

    if (Test-Path `$filePath -PathType Leaf) {
        `$bytes = [System.IO.File]::ReadAllBytes(`$filePath)
        if (`$filePath.EndsWith(".html")) { `$res.ContentType = "text/html; charset=utf-8" }
        elseif (`$filePath.EndsWith(".css")) { `$res.ContentType = "text/css; charset=utf-8" }
        elseif (`$filePath.EndsWith(".js")) { `$res.ContentType = "application/javascript; charset=utf-8" }
        `$res.ContentLength64 = `$bytes.Length
        `$res.OutputStream.Write(`$bytes, 0, `$bytes.Length)
    } else {
        `$res.StatusCode = 404
        `$b = [System.Text.Encoding]::UTF8.GetBytes("Not Found")
        `$res.OutputStream.Write(`$b, 0, `$b.Length)
    }
    `$res.OutputStream.Close()
}
`$listener.Stop()
`$listener.Close()
"@

$serverPs1 = Join-Path $root "scratch\test_server_timing.ps1"
[System.IO.File]::WriteAllText($serverPs1, $serverScript)

$serverProc = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File scratch/test_server_timing.ps1" -PassThru
Start-Sleep -Seconds 2

# Launch Headless Chrome
$tempProfile = Join-Path $env:TEMP ("chrome_cdp_timing_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$chromeProc = Start-Process "C:\Program Files\Google\Chrome\Application\chrome.exe" -ArgumentList @(
    "--remote-debugging-port=$cdpPort",
    "--user-data-dir=$tempProfile",
    "--headless=new",
    "--disable-gpu",
    "--no-first-run",
    "about:blank"
) -PassThru
Start-Sleep -Seconds 2

$ws = $null
try {
    $targets = Invoke-RestMethod "http://localhost:$cdpPort/json"
    $page = $targets | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync([System.Uri]::new($page.webSocketDebuggerUrl), [System.Threading.CancellationToken]::None).Wait()

    $cmdId = 0
    function Send-CDP($method, $params = @{}) {
        $script:cmdId++
        $id = $script:cmdId
        $msg = @{ id = $id; method = $method; params = $params } | ConvertTo-Json -Compress -Depth 10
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
            $str = [System.Text.Encoding]::UTF8.GetString($ms.ToArray())
            $json = $str | ConvertFrom-Json
            if ($json.id -eq $id) { return $json }
        }
    }

    function Eval-JS($expression) {
        $r = Send-CDP "Runtime.evaluate" @{ expression = $expression; returnByValue = $true; awaitPromise = $true }
        return $r.result.result.value
    }

    # Enable Network Domain to inspect requests and cookies
    Send-CDP "Network.enable" | Out-Null
    Send-CDP "Page.enable" | Out-Null

    # -----------------------------------------------------------
    # SCENARIO 1: First-time Saudi Visitor (No stored consent)
    # -----------------------------------------------------------
    Write-Host "`n--- Testing Scenario 1: First-time Saudi Arabia Visitor ---" -ForegroundColor Yellow
    Send-CDP "Network.clearBrowserCookies" | Out-Null
    Send-CDP "Storage.clearDataForOrigin" @{ origin = "http://localhost:$port"; storageTypes = "all" } | Out-Null
    Invoke-RestMethod "http://localhost:$port/set-geo?geo=SA" | Out-Null

    Send-CDP "Page.navigate" @{ url = "http://localhost:$port/?geo=SA" } | Out-Null
    Start-Sleep -Milliseconds 2500

    # Get Cookies
    $cookiesRes = Send-CDP "Network.getCookies" @{ urls = @("http://localhost:$port", "https://dailycalchubs.com") }
    $cookies = $cookiesRes.result.cookies
    $gaCookie = $cookies | Where-Object { $_.name -eq "_ga" }
    $gaPropCookie = $cookies | Where-Object { $_.name -like "_ga_*" }

    Write-Host "Cookie _ga found: $([bool]$gaCookie)" -ForegroundColor $(if ($gaCookie) { "Green" } else { "Red" })
    if ($gaCookie) {
        Write-Host "  _ga value: $($gaCookie.value), expires: $($gaCookie.expires)"
    }
    Write-Host "Cookie _ga_18Y3LNHDR8 found: $([bool]$gaPropCookie)" -ForegroundColor $(if ($gaPropCookie) { "Green" } else { "Red" })

    # Evaluate dataLayer and gtag state
    $evalSaudi = Eval-JS @"
    ({
        dataLayer: window.dataLayer.map(item => Array.from(item)),
        consentApplied: window.__dch_consent_applied,
        bannerNeeded: window.__dch_banner_needed,
        geo: window.__dch_geo
    })
"@

    # Extract consent signals from dataLayer
    $defaultSignals = @()
    $updateSignals = @()
    $configCommand = $null

    foreach ($entry in $evalSaudi.dataLayer) {
        if ($entry.Count -ge 3 -and $entry[0] -eq 'consent') {
            if ($entry[1] -eq 'default') {
                $defaultSignals += $entry[2]
            } elseif ($entry[1] -eq 'update') {
                $updateSignals += $entry[2]
            }
        } elseif ($entry.Count -ge 2 -and $entry[0] -eq 'config') {
            $configCommand = $entry[1]
        }
    }

    Write-Host "Total Consent Default commands in dataLayer: $($defaultSignals.Count)" -ForegroundColor Green
    foreach ($ds in $defaultSignals) {
        $reg = if ($ds.region) { "region: [" + ($ds.region -join ",") + "]" } else { "global" }
        Write-Host "  Default ($reg): analytics_storage=$($ds.analytics_storage), ad_storage=$($ds.ad_storage), wait=$($ds.wait_for_update)"
    }

    Write-Host "Consent Update commands: $($updateSignals.Count)"
    Write-Host "Config command target: $configCommand" -ForegroundColor Green

    $results.check1_timing.saudi = @{
        gaCookieCreated = [bool]$gaCookie
        gaCookieDetails = if ($gaCookie) { @{ name = $gaCookie.name; value = $gaCookie.value; expires = $gaCookie.expires } } else { $null }
        bannerNeeded = $evalSaudi.bannerNeeded
        geo = $evalSaudi.geo
        defaultsCount = $defaultSignals.Count
        configCalled = ($configCommand -eq "G-18Y3LNHDR8")
    }

    # -----------------------------------------------------------
    # SCENARIO 2: First-time UK Visitor (Prior Opt-In Mandated)
    # -----------------------------------------------------------
    Write-Host "`n--- Testing Scenario 2: First-time UK Visitor (Prior Opt-In) ---" -ForegroundColor Yellow
    Send-CDP "Network.clearBrowserCookies" | Out-Null
    Send-CDP "Storage.clearDataForOrigin" @{ origin = "http://localhost:$port"; storageTypes = "all" } | Out-Null
    Invoke-RestMethod "http://localhost:$port/set-geo?geo=GB" | Out-Null

    Send-CDP "Page.navigate" @{ url = "http://localhost:$port/?geo=GB" } | Out-Null
    Start-Sleep -Milliseconds 2500

    $ukCookiesRes = Send-CDP "Network.getCookies" @{ urls = @("http://localhost:$port", "https://dailycalchubs.com") }
    $ukCookies = $ukCookiesRes.result.cookies
    $ukGaCookie = $ukCookies | Where-Object { $_.name -eq "_ga" }

    $evalUk = Eval-JS @"
    ({
        bannerNeeded: window.__dch_banner_needed,
        bannerDisplay: (document.getElementById('cookieConsentBanner') ? window.getComputedStyle(document.getElementById('cookieConsentBanner')).display : 'none'),
        geo: window.__dch_geo
    })
"@

    Write-Host "UK Cookie _ga found: $([bool]$ukGaCookie) (Expected: False)" -ForegroundColor $(if (-not $ukGaCookie) { "Green" } else { "Red" })
    Write-Host "UK Banner Display: $($evalUk.bannerDisplay) (Expected: block)" -ForegroundColor $(if ($evalUk.bannerDisplay -eq 'block') { "Green" } else { "Red" })

    $results.check1_timing.uk = @{
        gaCookieCreated = [bool]$ukGaCookie
        bannerDisplay = $evalUk.bannerDisplay
        bannerNeeded = $evalUk.bannerNeeded
        geo = $evalUk.geo
    }

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    if ($chromeProc -and -not $chromeProc.HasExited) {
        Stop-Process -Id $chromeProc.Id -Force -ErrorAction SilentlyContinue
    }
    try {
        Invoke-RestMethod "http://localhost:$port/quit" -ErrorAction SilentlyContinue | Out-Null
    } catch {}
    if ($serverProc -and -not $serverProc.HasExited) {
        Stop-Process -Id $serverProc.Id -Force -ErrorAction SilentlyContinue
    }
}

$jsonResults = $results | ConvertTo-Json -Depth 5
[System.IO.File]::WriteAllText("C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\check1_timing_results.json", $jsonResults)
Write-Host "`nCheck 1 Results Saved to check1_timing_results.json" -ForegroundColor Cyan
