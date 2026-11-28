$content = Get-Content -Raw -Encoding UTF8 "theme.css"
$lines = $content -split "`r?`n"
for ($i = 5725; $i -lt 5745; $i++) {
    Write-Output "$($i+1): $($lines[$i])"
}
