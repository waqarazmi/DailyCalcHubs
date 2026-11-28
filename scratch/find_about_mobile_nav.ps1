$content = Get-Content -Raw -Encoding UTF8 "mobile-nav.js"
$lines = $content -split "`r?`n"
for ($i = 0; $i -lt $lines.Length; $i++) {
    if ($lines[$i] -match 'key:\s*[\x27\x22]about[\x27\x22]') {
        Write-Output "Found at line $($i+1)"
        for ($j = $i; $j -lt [Math]::Min($i + 50, $lines.Length); $j++) {
            Write-Output "$($j+1): $($lines[$j])"
            if ($lines[$j] -match '^\s*\}\s*,?') {
                # might be end of category
            }
        }
    }
}
