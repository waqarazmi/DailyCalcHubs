$port = 15678
$p = Start-Process powershell -ArgumentList "-ExecutionPolicy Bypass -File scratch/server_runner.ps1 -port $port" -PassThru
Start-Sleep -Seconds 2

try {
    $res1 = Invoke-WebRequest -Uri "http://localhost:$port/contact/" -UseBasicParsing
    Write-Output "Contact status: $($res1.StatusCode), size: $($res1.Content.Length)"
    $res2 = Invoke-WebRequest -Uri "http://localhost:$port/theme.css" -UseBasicParsing
    Write-Output "theme.css status: $($res2.StatusCode), size: $($res2.Content.Length)"
} finally {
    try {
        $null = Invoke-WebRequest -Uri "http://localhost:$port/quit" -UseBasicParsing -TimeoutSec 2
    } catch {}
    Start-Sleep -Seconds 1
    if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force }
}
