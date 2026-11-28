$content = Get-Content -Raw -Encoding UTF8 "mobile-nav.js"
$lines = $content -split "`r?`n"
for ($i = 0; $i -lt $lines.Length; $i++) {
    if ($lines[$i] -match 'initMobileNav\b') {
        Write-Output "initMobileNav at line $($i+1)"
        for ($j = $i; $j -lt [Math]::Min($i + 150, $lines.Length); $j++) {
            if ($lines[$j] -match 'about|About') {
                Write-Output "$($j+1): $($lines[$j])"
            }
        }
    }
}
