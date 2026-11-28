$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) 'privacy-policy/index.html'), [System.Text.Encoding]::UTF8)

# Check headings and sections
$headings = [regex]::Matches($txt, '<h[2-3][^>]*>(.*?)</h[2-3]>')
foreach ($h in $headings) {
    Write-Output ("HEADING: " + $h.Groups[1].Value.Trim())
}
