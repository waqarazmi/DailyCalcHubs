$files = Get-ChildItem -Recurse -Filter "*.html" | Where-Object { 
    $_.FullName -notmatch "scratch" -and $_.Name -ne "404.html" 
}

$patterns = @{}
foreach ($f in $files) {
    $c = [System.IO.File]::ReadAllText($f.FullName)
    if ($c -match '<div class="footer-legal-links">([\s\S]*?)</div>') {
        $content = $matches[1].Trim()
        $hasCookieSettings = $content -match 'cookie-settings'
        if (-not $hasCookieSettings) {
            # Find the last link
            $lastLink = ""
            if ($content -match '<a href="([^"]+)">([^<]+)</a>\s*$') {
                $lastLink = $matches[0]
            }
            if (-not $patterns.ContainsKey($lastLink)) {
                $patterns[$lastLink] = 0
            }
            $patterns[$lastLink]++
        }
    } else {
        Write-Output "No footer-legal-links found in $($f.FullName)"
    }
}

Write-Output "Last link patterns without cookie-settings:"
foreach ($k in $patterns.Keys) {
    Write-Output "Count: $($patterns[$k]) | LastLink: $k"
}
