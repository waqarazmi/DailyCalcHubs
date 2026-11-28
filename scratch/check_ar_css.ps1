$lines = Get-Content theme.css
for ($i = 0; $i -lt $lines.Count; $i++) {
    $line = $lines[$i]
    if ($line -match 'lang="ar"|dir="rtl"' -and $line -match 'nav-dropdown|aboutUs|category-dropdown') {
        Write-Host "$($i+1): $line"
    }
}
