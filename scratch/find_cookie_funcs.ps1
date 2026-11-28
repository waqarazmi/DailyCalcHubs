$tracked = git ls-files

foreach ($f in $tracked) {
    if ($f -match '\.(js|html)$') {
        $txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $f), [System.Text.Encoding]::UTF8)
        if ($txt -match 'handleCookieChoice|cookieConsentBanner') {
            $lineMatches = [regex]::Matches($txt, '(?n)^.*?(handleCookieChoice|cookieConsentBanner).*?$')
            Write-Output ("FILE: " + $f + " (Matches: " + $lineMatches.Count + ")")
        }
    }
}
