$content = Get-Content -Raw -Encoding UTF8 "mobile-nav.js"
$lines = $content -split "`r?`n"
for ($i = 0; $i -lt $lines.Length; $i++) {
    if ($lines[$i] -match 'about|About|DCH_DEFAULT_NAV_DATA') {
        Write-Output "$($i+1): $($lines[$i])"
    }
}
