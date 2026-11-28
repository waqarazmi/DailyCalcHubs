$trackedFiles = git ls-files

$findings = @()

foreach ($f in $trackedFiles) {
    if ($f -match '\.(html|js|json|css)$') {
        $fullPath = Join-Path (Get-Location) $f
        if (Test-Path $fullPath) {
            $content = [System.IO.File]::ReadAllText($fullPath, [System.Text.Encoding]::UTF8)
            $matchesList = @()
            if ($content -match 'gtag\(|googletagmanager|G-[A-Z0-9]+') { $matchesList += 'GA4/GTag' }
            if ($content -match 'cookie-banner|cookieConsent|consent|cookie-settings|consent-mode') { $matchesList += 'Cookie/Consent' }
            if ($content -match 'adsbygoogle|ca-pub-') { $matchesList += 'AdSense' }
            if ($content -match 'ownerMode|dch_owner|adminMode|isOwner|Owner Mode') { $matchesList += 'OwnerMode' }
            
            if ($matchesList.Count -gt 0) {
                $findings += [PSCustomObject]@{
                    Path = $f
                    Tags = ($matchesList -join ', ')
                }
            }
        }
    }
}

Write-Output ("Total files found with matches: " + $findings.Count)
$findings | Group-Object Tags | ForEach-Object {
    Write-Output ("=== " + $_.Name + " (" + $_.Count + " files) ===")
    $_.Group | Select-Object -First 10 | ForEach-Object { Write-Output ("  " + $_.Path) }
}
