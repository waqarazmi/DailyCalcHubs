for ($i = 1; $i -le 30; $i++) {
    Start-Sleep -Seconds 3
    $cb = Get-Random
    $content = curl.exe -s "https://dailycalchubs.com/ar/saudi-iqama-calculator/?cb=$cb"
    $hasNew = $content | Select-String -Pattern "القطاع الخاص \(الشركات\)"
    $hasOld = $content | Select-String -Pattern "القطاع الخاص \(الشركات والمؤسسات التجارية\)"
    
    if ($hasNew -and -not $hasOld) {
        Write-Host "SUCCESS: Cloudflare deployment is LIVE! (Attempt $i)"
        break
    } else {
        Write-Host "Attempt $i - waiting for Cloudflare deployment..."
    }
}
