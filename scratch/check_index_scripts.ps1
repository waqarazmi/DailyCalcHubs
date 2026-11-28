$index = [System.IO.File]::ReadAllText((Join-Path (Get-Location) 'index.html'), [System.Text.Encoding]::UTF8)

# Check head scripts
$headMatch = [regex]::Match($index, '(?s)<head>(.*?)</head>')
if ($headMatch.Success) {
    Write-Output "=== HEAD SCRIPTS ==="
    $scripts = [regex]::Matches($headMatch.Groups[1].Value, '(?s)<script[^>]*>.*?</script>')
    foreach ($s in $scripts) {
        Write-Output "--- SCRIPT ---"
        Write-Output $s.Value.Substring(0, [Math]::Min(500, $s.Value.Length))
    }
}

# Check footer or body scripts
$scriptsInBody = [regex]::Matches($index, '(?s)<script[^>]*>.*?</script>')
Write-Output ("Total scripts in index.html: " + $scriptsInBody.Count)

# Check cookie banner markup
$cookieBannerMatch = [regex]::Matches($index, '(?s)<div[^>]*class=["''][^"'']*(?:cookie|consent)[^"'']*["''][^>]*>.*?</div>')
Write-Output ("Cookie banner div matches: " + $cookieBannerMatch.Count)
foreach ($cb in $cookieBannerMatch) {
    Write-Output "--- COOKIE BANNER HTML ---"
    Write-Output $cb.Value.Substring(0, [Math]::Min(1000, $cb.Value.Length))
}
