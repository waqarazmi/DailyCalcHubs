$content = Get-Content -Raw -Encoding UTF8 "about/index.html"
$lines = $content -split "`r?`n"
for ($i = 450; $i -lt [Math]::Min(550, $lines.Length); $i++) {
    Write-Output "$($i+1): $($lines[$i])"
}
