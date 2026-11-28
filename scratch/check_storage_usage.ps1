$tracked = git ls-files

$storageMatches = @()

foreach ($f in $tracked) {
    if ($f -match '\.(js|html)$') {
        $txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $f), [System.Text.Encoding]::UTF8)
        $matchesList = [regex]::Matches($txt, '(?i)(?:localStorage|sessionStorage)\.(?:getItem|setItem|removeItem)\s*\(\s*["'']([^"'']+)["'']')
        foreach ($m in $matchesList) {
            $storageMatches += [PSCustomObject]@{
                File = $f
                Storage = $m.Value
                Key = $m.Groups[1].Value
            }
        }
        $cookieMatches = [regex]::Matches($txt, 'document\.cookie')
        if ($cookieMatches.Count -gt 0) {
            Write-Output ("DOCUMENT.COOKIE IN: " + $f)
        }
    }
}

Write-Output "=== UNIQUE STORAGE KEYS IN CODEBASE ==="
$storageMatches | Select-Object -Property Key -Unique | Format-Table -AutoSize
