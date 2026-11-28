$scratchDir = Join-Path (Get-Location) "scratch"
$files = Get-ChildItem -Recurse -Filter "*.html" | Where-Object { 
    (-not $_.FullName.StartsWith($scratchDir)) -and ($_.Name -ne "404.html") -and ($_.Name -ne "index.html" -or ($_.FullName -notmatch "Live\\index.html" -and $_.FullName -notmatch "Live\\ar\\index.html"))
}

Write-Output "Files to process: $($files.Count)"

$headUpdated = 0
$footerAUpdated = 0
$footerBUpdated = 0
$footerAlreadyHas = 0
$failedHead = [System.Collections.Generic.List[string]]::new()
$failedFooter = [System.Collections.Generic.List[string]]::new()

foreach ($f in $files) {
    $bytes = [System.IO.File]::ReadAllBytes($f.FullName)
    $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
    $enc = if ($hasBom) { [System.Text.UTF8Encoding]::new($true) } else { [System.Text.UTF8Encoding]::new($false) }
    $content = [System.IO.File]::ReadAllText($f.FullName, $enc)
    $isArabic = ($f.FullName -match "\\ar\\")
    $hasCR = $content.Contains("`r`n")
    $nl = if ($hasCR) { "`r`n" } else { "`n" }

    # Test Head replacement regex
    # Pattern matching the 4 default lines
    $headPattern = '(?s)<!-- Google Consent Mode v2 Default State -->\s*<script>\s*window\.dataLayer\s*=\s*window\.dataLayer\s*\|\|\s*\[\];\s*function\s+gtag\(\)\{dataLayer\.push\(arguments\);\}\s*gtag\(''consent'',\s*''default'',\s*\{\s*''ad_storage'':\s*''denied'',\s*''analytics_storage'':\s*''denied'',\s*''ad_user_data'':\s*''denied'',\s*''ad_personalization'':\s*''denied''\s*\}\);\s*</script>'
    
    if ($content -match $headPattern) {
        $headUpdated++
    } else {
        $failedHead.Add($f.FullName)
    }

    # Test Footer
    if ($content.Contains('cookie-settings')) {
        $footerAlreadyHas++
    } elseif ($content -match '(?s)(<div class="footer-legal-links">[\s\S]*?)(</div>)') {
        $footerAUpdated++
    } elseif ($content -match '(?i)(<li><a href="[^"]*?/disclaimer/[^"]*?">.*?</a></li>)') {
        $footerBUpdated++
    } else {
        $failedFooter.Add($f.FullName)
    }
}

Write-Output "Head match count: $headUpdated / $($files.Count)"
Write-Output "Footer A count: $footerAUpdated"
Write-Output "Footer B count: $footerBUpdated"
Write-Output "Footer already has: $footerAlreadyHas"
Write-Output "Total footer covered: $($footerAUpdated + $footerBUpdated + $footerAlreadyHas) / $($files.Count)"

if ($failedHead.Count -gt 0) {
    Write-Output "Failed head files:"
    foreach ($h in $failedHead) { Write-Output "  $h" }
}

if ($failedFooter.Count -gt 0) {
    Write-Output "Failed footer files:"
    foreach ($ft in $failedFooter) { Write-Output "  $ft" }
}
