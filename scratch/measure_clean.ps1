param([int]$CdpPort = 9891)
$ErrorActionPreference = "Stop"

try { Get-Process -Name "chrome" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*$CdpPort*" } | Stop-Process -Force } catch {}

$chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
if (-not (Test-Path $chromePath)) { $chromePath = "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" }
$tempProfile = Join-Path $env:TEMP ("chrome_mc_" + [System.Guid]::NewGuid().ToString("N"))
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

    $cmdId = 200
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

    [void](Send-Cmd "Page.navigate" @{ url = "https://dailycalchubs.com/ar/saudi-iqama-calculator/" })
    Start-Sleep -Seconds 3

    $js = @'
(() => {
    const sel = document.getElementById('workerType');
    const cs = window.getComputedStyle(sel);
    const canvas = document.createElement('canvas');
    const ctx = canvas.getContext('2d');
    ctx.font = cs.fontWeight + ' ' + cs.fontSize + ' ' + cs.fontFamily;

    const list = [
        // Dropdown A options
        { key: "A1_orig", text: "\u0627\u0644\u0642\u0637\u0627\u0639 \u0627\u0644\u062E\u0627\u0635 (\u0627\u0644\u0634\u0631\u0643\u0627\u062a \u0648\u0627\u0644\u0645\u0624\u0633\u0633\u0627\u062a \u0627\u0644\u062A\u062C\u0627\u0631\u064A\u0629)" },
        { key: "A1_opt1", text: "\u0627\u0644\u0642\u0637\u0627\u0639 \u0627\u0644\u062E\u0627\u0635 (\u0627\u0644\u0634\u0631\u0643\u0627\u062a \u0648\u0627\u0644\u0645\u0624\u0633\u0633\u0627\u062a)" },
        { key: "A1_opt2", text: "\u0627\u0644\u0642\u0637\u0627\u0639 \u0627\u0644\u062E\u0627\u0635 (\u0634\u0631\u0643\u0627\u062a \u0648\u0645\u0624\u0633\u0633\u0627\u062a)" },
        { key: "A1_opt3", text: "\u0627\u0644\u0642\u0637\u0627\u0639 \u0627\u0644\u062E\u0627\u0635 (\u0627\u0644\u0634\u0631\u0643\u0627\u062a)" },
        { key: "A2_orig", text: "\u0627\u0644\u0639\u0645\u0627\u0644\u0629 \u0627\u0644\u0645\u0646\u0632\u0644\u064A\u0629 (\u0633\u0627\u0626\u0642 \u062E\u0627\u0635\u060C \u0639\u0627\u0645\u0644\u0629\u060C \u062D\u0627\u0631\u0633)" },
        { key: "A2_opt1", text: "\u0627\u0644\u0639\u0645\u0627\u0644\u0629 \u0627\u0644\u0645\u0646\u0632\u0644\u064A\u0629 (\u0627\u0644\u0623\u0641\u0631\u0627\u062f)" },
        { key: "A2_opt2", text: "\u0627\u0644\u0639\u0645\u0627\u0644\u0629 \u0627\u0644\u0645\u0646\u0632\u0644\u064A\u0629 (\u0633\u0627\u0626\u0642\u060C \u0639\u0627\u0645\u0644\u0629)" },
        { key: "A2_opt3", text: "\u0627\u0644\u0639\u0645\u0627\u0644\u0629 \u0627\u0644\u0645\u0646\u0632\u0644\u064A\u0629 (\u0623\u0641\u0631\u0627\u062f)" },
        { key: "A3_orig", text: "\u0627\u0644\u0645\u0646\u0634\u0622\u062a \u0627\u0644\u0635\u063A\u064A\u0631\u0629 (\u0645\u0639\u0641\u0627\u0629 \u062D\u062A\u0649 \u0627\u0644\u062D\u062F \u0627\u0644\u0646\u0638\u0627\u0645\u064A)" },
        { key: "A3_opt1", text: "\u0627\u0644\u0645\u0646\u0634\u0622\u062a \u0627\u0644\u0635\u063A\u064A\u0631\u0629 (\u0627\u0644\u0645\u0639\u0641\u0627\u0629)" },
        { key: "A3_opt2", text: "\u0627\u0644\u0645\u0646\u0634\u0622\u062a \u0627\u0644\u0635\u063A\u064A\u0631\u0629 (\u0645\u0639\u0641\u0627\u0629 \u0646\u0638\u0627\u0645\u0627\u064B)" },
        
        // Dropdown B options
        { key: "B1_orig", text: "\u0627\u0644\u0639\u0645\u0627\u0644\u0629 \u0627\u0644\u0641\u0627\u0626\u0636\u0629 \u0639\u0646 \u0646\u0633\u0628\u0629 \u0627\u0644\u0633\u0639\u0648\u062f\u064A\u064A\u0646 (800 \u0631.\u0633 / \u0634\u0647\u0631)" },
        { key: "B1_opt1", text: "\u0627\u0644\u0639\u0645\u0627\u0644\u0629 \u0627\u0644\u0641\u0627\u0626\u0636\u0629 (800 \u0631.\u0633 / \u0634\u0647\u0631)" },
        { key: "B1_opt2", text: "\u0627\u0644\u0639\u0645\u0627\u0644\u0629 \u0627\u0644\u0641\u0627\u0626\u0636\u0629 (800 \u0631.\u0633)" },
        { key: "B1_opt3", text: "\u0639\u0645\u0627\u0644\u0629 \u0641\u0627\u0626\u0636\u0629 (800 \u0631.\u0633)" },
        { key: "B1_opt4", text: "\u0641\u0627\u0626\u0636\u0629 \u0639\u0646 \u0627\u0644\u0646\u0633\u0628\u0629 (800 \u0631.\u0633)" },
        { key: "B2_orig", text: "\u0627\u0644\u0639\u0645\u0627\u0644\u0629 \u0627\u0644\u0645\u0633\u0627\u0648\u064A\u0629 \u0644\u0646\u0633\u0628\u0629 \u0627\u0644\u0633\u0639\u0648\u062f\u064A\u064A\u0646 \u0623\u0648 \u0623\u0642\u0644 (700 \u0631.\u0633 / \u0634\u0647\u0631)" },
        { key: "B2_opt1", text: "\u0627\u0644\u0639\u0645\u0627\u0644\u0629 \u0627\u0644\u0645\u0633\u0627\u0648\u064A\u0629 \u0623\u0648 \u0623\u0642\u0644 (700 \u0631.\u0633)" },
        { key: "B2_opt2", text: "\u0627\u0644\u0645\u0633\u0627\u0648\u064A\u0629 \u0623\u0648 \u0627\u0644\u0623\u0642\u0644 (700 \u0631.\u0633)" },
        { key: "B2_opt3", text: "\u0639\u0645\u0627\u0644\u0629 \u0645\u0633\u0627\u0648\u064A\u0629 \u0623\u0648 \u0623\u0642\u0644 (700 \u0631.\u0633)" },
        { key: "B2_opt4", text: "\u0645\u0633\u0627\u0648\u064A\u0629 \u0644\u0644\u0646\u0633\u0628\u0629 \u0623\u0648 \u0623\u0642\u0644 (700 \u0631.\u0633)" }
    ];

    return JSON.stringify(list.map(item => ({
        key: item.key,
        charCount: item.text.length,
        widthPx: Math.round(ctx.measureText(item.text).width),
        under230: Math.round(ctx.measureText(item.text).width) <= 230
    })));
})()
'@

    $res = Send-Cmd "Runtime.evaluate" @{ expression = $js; returnByValue = $true }
    $jsonStr = $res.result.result.value
    $jsonObj = $jsonStr | ConvertFrom-Json
    $jsonObj | Format-Table -AutoSize | Out-String | Write-Host

} finally {
    if ($ws -and $ws.State -eq [System.Net.WebSockets.WebSocketState]::Open) {
        $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()
    }
    if ($chromeProcess -and -not $chromeProcess.HasExited) { $chromeProcess.Kill() }
    if (Test-Path $tempProfile) { Remove-Item -Path $tempProfile -Recurse -Force -ErrorAction SilentlyContinue }
}
