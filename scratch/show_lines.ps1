$lines = Get-Content -Path "mobile-nav.js"
for ($i = 9; $i -lt 45; $i++) {
    Write-Host "$($i+1): $($lines[$i])"
}
