param(
    [int]$CdpPort = 9981
)
$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_live_sub_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 12000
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
            $str = [System.Text.Encoding]::UTF8.GetString($ms.ToArray())
            $json = $str | ConvertFrom-Json
            if ($json.id -eq $id) { return $json }
        }
    }

    Send-Cmd "Page.enable" | Out-Null
    Send-Cmd "Page.navigate" @{ url = "https://dailycalchubs.com/contact/" } | Out-Null
    Start-Sleep -Seconds 2

    # Single controlled submission using verified owner mailbox
    $submitJs = @"
    (async () => {
        const payload = {
            name: 'Waqar Azmi (QA Verification)',
            email: 'waqarazmi73@gmail.com',
            ticket_id: 'DCH-' + new Date().toISOString().slice(0,10).replace(/-/g,'') + '-QA01',
            submission_time: new Date().toISOString().replace('T', ' ').slice(0, 16) + ' AST',
            category: 'Saudi Iqama Calculator',
            subject: 'Automated Immediate Dispatch Verification',
            message: 'Harmless live verification inquiry testing immediate visitor acknowledgement dispatch without artificial scheduling delays.',
            triage_topic: 'Saudi Iqama Renewal Fee Schedule',
            grounded_answer: 'The annual Saudi Iqama renewal fee consists of 650 SAR for the Jawazat residency permit and statutory Maktab Amal financial consideration.',
            guide_url: '/saudi-iqama-calculator/',
            guide_name: 'Saudi Iqama Calculator',
            lang: 'en'
        };

        const res = await fetch('/api/contact', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json'
            },
            body: JSON.stringify(payload)
        });

        const data = await res.json();
        return {
            status: res.status,
            ok: res.ok,
            data: data
        };
    })()
"@

    $evalRes = Send-Cmd "Runtime.evaluate" @{ expression = $submitJs; returnByValue = $true; awaitPromise = $true }
    $subResult = $evalRes.result.result.value
    Write-Host "Live Submission Result:"
    Write-Host "  HTTP Status: $($subResult.status), OK: $($subResult.ok)"
    Write-Host "  Ticket ID: $($subResult.data.ticket_id)"
    Write-Host "  Success: $($subResult.data.success)"
    Write-Host "  Dispatched At: $($subResult.data.dispatched_at)"
    Write-Host "  Email ID (Resend): $($subResult.data.email_id)"

    # Save to json file
    $subResult | ConvertTo-Json -Depth 5 | Set-Content -Path "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\live_controlled_submission.json" -Encoding UTF8

} finally {
    try { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait() } catch {}
    try { Stop-Process -Id $chromeProcess.Id -Force } catch {}
    try { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}
