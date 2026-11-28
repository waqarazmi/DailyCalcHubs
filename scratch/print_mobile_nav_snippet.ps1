$content = Get-Content -Raw -Encoding UTF8 "mobile-nav.js"
$lines = $content -split "`r?`n"
for ($i = 615; $i -lt [Math]::Min(720, $lines.Length); $i++) {
    Write-Output "$($i+1): $($lines[$i])"
}
