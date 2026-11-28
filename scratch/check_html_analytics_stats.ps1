$tracked = git ls-files

$stats = @{
    TotalHtml = 0
    HasOwnerMode = 0
    HasGtagDefaultConsent = 0
    HasAdSense = 0
    HasGA4Script = 0
    HasGA4Config = 0
    HasThemeJs = 0
    HasHardcodedBanner = 0
    HasInlineHandleChoice = 0
}

foreach ($f in $tracked) {
    if ($f -match '\.html$') {
        $stats.TotalHtml++
        $txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $f), [System.Text.Encoding]::UTF8)
        if ($txt -match 'owner-mode\.js') { $stats.HasOwnerMode++ }
        if ($txt -match "gtag\('consent',\s*'default'") { $stats.HasGtagDefaultConsent++ }
        if ($txt -match 'adsbygoogle\.js') { $stats.HasAdSense++ }
        if ($txt -match 'googletagmanager\.com/gtag/js\?id=G-18Y3LNHDR8') { $stats.HasGA4Script++ }
        if ($txt -match "gtag\('config',\s*'G-18Y3LNHDR8'") { $stats.HasGA4Config++ }
        if ($txt -match 'theme\.js') { $stats.HasThemeJs++ }
        if ($txt -match 'id=["'']cookieConsentBanner["'']') { $stats.HasHardcodedBanner++ }
        if ($txt -match 'function\s+handleCookieChoice') { $stats.HasInlineHandleChoice++ }
    }
}

foreach ($k in $stats.Keys) {
    Write-Output ("{0,-25} : {1}" -f $k, $stats[$k])
}
