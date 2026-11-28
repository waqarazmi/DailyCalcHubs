$content = Get-Content -Raw -Encoding UTF8 "about/index.html"
$lines = $content -split "`r?`n"
for ($i = 0; $i -lt [Math]::Min(150, $lines.Length); $i++) {
    if ($lines[$i] -match 'about|About|nav') {
        Write-Output "$($i+1): $($lines[$i])"
    }
}
