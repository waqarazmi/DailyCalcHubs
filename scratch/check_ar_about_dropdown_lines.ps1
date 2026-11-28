$content = Get-Content -Raw -Encoding UTF8 "ar/about/index.html"
$lines = $content -split "`r?`n"
for ($i = 0; $i -lt $lines.Length; $i++) {
    if ($lines[$i] -match 'aboutUsDropdown') {
        Write-Output "Found at line $($i+1)"
        for ($j = $i; $j -lt [Math]::Min($i + 30, $lines.Length); $j++) {
            Write-Output "$($j+1): $($lines[$j])"
        }
        break
    }
}
