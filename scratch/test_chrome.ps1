$temp = Join-Path $env:TEMP ("chrome_test_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $temp -Force | Out-Null
$p = Start-Process "C:\Program Files\Google\Chrome\Application\chrome.exe" -ArgumentList @(
    "--remote-debugging-port=9988",
    "--user-data-dir=$temp",
    "--headless=new",
    "about:blank"
) -PassThru
Start-Sleep -Seconds 3
try {
    $res = Invoke-RestMethod "http://localhost:9988/json" -TimeoutSec 3
    Write-Output "CDP RESPONSE:"
    Write-Output ($res | ConvertTo-Json -Depth 2)
} catch {
    Write-Error $_
} finally {
    Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force $temp -ErrorAction SilentlyContinue
}
