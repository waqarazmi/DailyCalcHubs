try {
    $r = Invoke-WebRequest -Uri "https://dailycalchubs.com/saudi-iqama-calculator/" -UseBasicParsing -TimeoutSec 10
    Write-Host "Live Status: $($r.StatusCode)"
} catch {
    Write-Host "Live Error: $($_.Exception.Message)"
}
