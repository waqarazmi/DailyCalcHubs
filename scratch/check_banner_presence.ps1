$tracked = git ls-files

$hardcoded = @()
$notHardcoded = @()

foreach ($f in $tracked) {
    if ($f -match '\.html$') {
        $txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $f), [System.Text.Encoding]::UTF8)
        if ($txt -match 'id=["'']cookieConsentBanner["'']') {
            $hardcoded += $f
        } else {
            $notHardcoded += $f
        }
    }
}

Write-Output ("Files with HARDCODED #cookieConsentBanner: " + $hardcoded.Count)
$hardcoded | Select-Object -First 10 | ForEach-Object { Write-Output ("  " + $_) }

Write-Output ("Files WITHOUT hardcoded banner (injected by theme.js): " + $notHardcoded.Count)
$notHardcoded | Select-Object -First 10 | ForEach-Object { Write-Output ("  " + $_) }
