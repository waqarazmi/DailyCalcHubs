param([int]$CdpPort = 9899)
$ErrorActionPreference = "Stop"

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_measure_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempProfile -Force | Out-Null

$chromeProcess = Start-Process -FilePath $chromePath -ArgumentList @(
    "--remote-debugging-port=$CdpPort",
    "--user-data-dir=$tempProfile",
    "--no-first-run",
    "--no-default-browser-check",
    "--headless=new"
) -PassThru

Start-Sleep -Seconds 2

try {
    $targetsJson = Invoke-RestMethod -Uri "http://localhost:$CdpPort/json"
    $pageTarget = $targetsJson | Where-Object { $_.type -eq "page" } | Select-Object -First 1
    $wsUri = [System.Uri]::new($pageTarget.webSocketDebuggerUrl)
    $ws = [System.Net.WebSockets.ClientWebSocket]::new()
    $ws.ConnectAsync($wsUri, [System.Threading.CancellationToken]::None).Wait()

    $cmdId = 1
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

    [void](Send-Cmd "Page.navigate" @{ url = "https://dailycalchubs.com/ar/saudi-iqama-calculator/" })
    Start-Sleep -Seconds 3

    $candidatesJs = @'
(() => {
    // Wait for fonts to load
    return document.fonts.ready.then(() => {
        const sel = document.getElementById('workerType');
        const cs = window.getComputedStyle(sel);
        const canvas = document.createElement('canvas');
        const ctx = canvas.getContext('2d');
        ctx.font = cs.fontWeight + ' ' + cs.fontSize + ' ' + cs.fontFamily;

        const candidates = {
            "workerType": [
                { id: "A1_orig", text: "القطاع الخاص (الشركات والمؤسسات التجارية)" },
                { id: "A1_opt1", text: "القطاع الخاص (الشركات والمؤسسات)" },
                { id: "A1_opt2", text: "القطاع الخاص (شركات ومؤسسات)" },
                { id: "A1_opt3", text: "القطاع الخاص (الشركات)" },
                { id: "A2_orig", text: "العمالة المنزلية (سائق خاص، عاملة، حارس)" },
                { id: "A2_opt1", text: "العمالة المنزلية (الأفراد والكفالة)" },
                { id: "A2_opt2", text: "العمالة المنزلية (سائق، عاملة)" },
                { id: "A2_opt3", text: "العمالة المنزلية (كفالة أفراد)" },
                { id: "A3_orig", text: "المنشآت الصغيرة (معفاة حتى الحد النظامي)" },
                { id: "A3_opt1", text: "المنشآت الصغيرة (معفاة نظاماً)" },
                { id: "A3_opt2", text: "المنشآت الصغيرة (المنشآت المعفاة)" },
                { id: "A3_opt3", text: "المنشآت الصغيرة (المعفاة)" }
            ],
            "maktabCategory": [
                { id: "B1_orig", text: "العمالة الفائضة عن نسبة السعوديين (800 ر.س / شهر)" },
                { id: "B1_opt1", text: "العمالة الفائضة (800 ر.س / شهر)" },
                { id: "B1_opt2", text: "العمالة الفائضة عن النسبة (800 ر.س)" },
                { id: "B1_opt3", text: "فائضة عن النسبة (800 ر.س / شهر)" },
                { id: "B2_orig", text: "العمالة المساوية لنسبة السعوديين أو أقل (700 ر.س / شهر)" },
                { id: "B2_opt1", text: "المساوية للنسبة أو أقل (700 ر.س)" },
                { id: "B2_opt2", text: "العمالة المساوية أو أقل (700 ر.س)" },
                { id: "B2_opt3", text: "العمالة المساوية أو أقل (700 ر.س / شهر)" },
                { id: "B2_opt4", text: "مساوية للنسبة أو أقل (700 ر.س/شهر)" },
                { id: "B2_opt5", text: "العمالة المساوية (700 ر.س / شهر)" }
            ]
        };

        const results = {};
        for (const [group, items] of Object.entries(candidates)) {
            results[group] = items.map(item => ({
                id: item.id,
                text: item.text,
                charCount: item.text.length,
                widthPx: Math.round(ctx.measureText(item.text).width),
                isUnder230: Math.round(ctx.measureText(item.text).width) <= 230
            }));
        }
        return results;
    });
})()
'@
    $res = Exec-Js $candidatesJs
    $res | ConvertTo-Json -Depth 5 | Write-Host

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    if ($chromeProcess -and -not $chromeProcess.HasExited) { $chromeProcess.Kill() }
    if (Test-Path $tempProfile) { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue }
}
