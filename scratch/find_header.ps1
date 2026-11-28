$content = Get-Content -Raw -Encoding UTF8 "about/index.html"
$lines = $content -split "`r?`n"
for ($i = 0; $i -lt $lines.Length; $i++) {
    if ($lines[$i] -match '<header') {
        Write-Output "Header at line $($i+1)"
        for ($j = $i; $j -lt [Math]::Min($i + 100, $lines.Length); $j++) {
            Write-Output "$($j+1): $($lines[$j])"
            if ($lines[$j] -match '</header>') { break }
        }
        break
    }
}
