$tracked = git ls-files

$insMatches = @()
$pushMatches = @()

foreach ($f in $tracked) {
    if ($f -match '\.(html|js)$') {
        $txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $f), [System.Text.Encoding]::UTF8)
        if ($txt -match '<ins[^>]*adsbygoogle') {
            $insMatches += $f
        }
        if ($txt -match 'adsbygoogle\.push') {
            $pushMatches += $f
        }
    }
}

Write-Output ("Files with <ins class='adsbygoogle'>: " + $insMatches.Count)
$insMatches | ForEach-Object { Write-Output ("  " + $_) }

Write-Output ("Files with adsbygoogle.push: " + $pushMatches.Count)
$pushMatches | ForEach-Object { Write-Output ("  " + $_) }
