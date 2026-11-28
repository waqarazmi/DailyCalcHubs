$content = Get-Content -Raw -Encoding UTF8 "theme.css"
$lines = $content -split "`r?`n"
for ($i = 5740; $i -lt [Math]::Min(5770, $lines.Length); $i++) {
    Write-Output "$($i+1): $($lines[$i])"
}
