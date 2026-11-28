$content = Get-Content -Raw -Encoding UTF8 "theme.css"
$lines = $content -split "`r?`n"
for ($i = 5760; $i -lt 5785; $i++) {
    Write-Output "$($i+1): $($lines[$i])"
}
