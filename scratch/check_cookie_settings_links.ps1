$tracked = git ls-files

$cookieLinks = @()

foreach ($f in $tracked) {
    if ($f -match '\.html$') {
        $txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $f), [System.Text.Encoding]::UTF8)
        if ($txt -match 'cookie-settings|إعدادات ملفات تعريف الارتباط|Cookie Settings') {
            $cookieLinks += $f
        }
    }
}

Write-Output ("Files with Cookie Settings link: " + $cookieLinks.Count)
$cookieLinks | Select-Object -First 10 | ForEach-Object { Write-Output ("  " + $_) }
