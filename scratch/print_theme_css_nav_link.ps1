$content = Get-Content -Raw -Encoding UTF8 "theme.css"
$lines = $content -split "`r?`n"
for ($i = 3075; $i -lt 3095; $i++) {
    Write-Output "$($i+1): $($lines[$i])"
}
