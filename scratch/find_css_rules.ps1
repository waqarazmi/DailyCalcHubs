$content = Get-Content -Raw -Encoding UTF8 "theme.css"
$lines = $content -split "`r?`n"
for ($i = 0; $i -lt $lines.Length; $i++) {
    if ($lines[$i] -match 'about-hub-link|nav-link-item\.active') {
        Write-Output "$($i+1): $($lines[$i])"
        for ($j = $i; $j -lt [Math]::Min($i + 25, $lines.Length); $j++) {
            Write-Output "  $($j+1): $($lines[$j])"
        }
    }
}
