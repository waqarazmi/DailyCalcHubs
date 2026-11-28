$content = Get-Content -Raw -Encoding UTF8 "mobile-nav.js"
$lines = $content -split "`r?`n"
for ($i = 15; $i -lt 80; $i++) {
    Write-Output "$($i+1): $($lines[$i])"
}
