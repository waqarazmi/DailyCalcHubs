$tracked = git ls-files

$duplicates = @()

foreach ($f in $tracked) {
    if ($f -match '\.html$') {
        $txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $f), [System.Text.Encoding]::UTF8)
        $gaMatches = [regex]::Matches($txt, 'googletagmanager\.com/gtag/js')
        $configMatches = [regex]::Matches($txt, "gtag\('config'")
        $adMatches = [regex]::Matches($txt, 'adsbygoogle\.js')
        $consentDefaultMatches = [regex]::Matches($txt, "gtag\('consent',\s*'default'")

        if ($gaMatches.Count -gt 1 -or $configMatches.Count -gt 1 -or $adMatches.Count -gt 1 -or $consentDefaultMatches.Count -gt 1) {
            $duplicates += [PSCustomObject]@{
                File = $f
                GtagScripts = $gaMatches.Count
                GtagConfigs = $configMatches.Count
                AdScripts = $adMatches.Count
                ConsentDefaults = $consentDefaultMatches.Count
            }
        }
    }
}

Write-Output ("Files with DUPLICATE tags: " + $duplicates.Count)
if ($duplicates.Count -gt 0) {
    $duplicates | Format-Table -AutoSize
}
