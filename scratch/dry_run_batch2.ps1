$scratchDir = Join-Path (Get-Location) "scratch"
$files = Get-ChildItem -Recurse -Filter "*.html" | Where-Object { 
    (-not $_.FullName.StartsWith($scratchDir)) -and ($_.Name -ne "404.html") -and ($_.Name -ne "index.html" -or ($_.FullName -notmatch "Live\\index.html" -and $_.FullName -notmatch "Live\\ar\\index.html"))
}

$footerAUpdated = 0
$footerBUpdated = 0
$footerAlreadyHas = 0
$failedFooter = [System.Collections.Generic.List[string]]::new()

foreach ($f in $files) {
    $content = [System.IO.File]::ReadAllText($f.FullName)
    if ($content.Contains('cookie-settings')) {
        $footerAlreadyHas++
    } elseif ($content -match '(?s)(<div class="footer-legal-links">[\s\S]*?)(</div>)') {
        $footerAUpdated++
    } elseif ($content -match '(?i)(<a href="[^"]*?/disclaimer/[^"]*?">.*?</a>\s*</li>)') {
        $footerBUpdated++
    } else {
        $failedFooter.Add($f.FullName)
    }
}

Write-Output "Footer A count: $footerAUpdated"
Write-Output "Footer B count: $footerBUpdated"
Write-Output "Footer already has: $footerAlreadyHas"
Write-Output "Total footer covered: $($footerAUpdated + $footerBUpdated + $footerAlreadyHas) / $($files.Count)"

if ($failedFooter.Count -gt 0) {
    Write-Output "Failed footer files:"
    foreach ($ft in $failedFooter) { Write-Output "  $ft" }
}
