$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) 'saudi-salary-calculator/index.html'), [System.Text.Encoding]::UTF8)
$footerMatch = [regex]::Match($txt, '(?s)<footer[^>]*>.*?</footer>')
if ($footerMatch.Success) {
    $links = [regex]::Matches($footerMatch.Value, '<a\s+[^>]*href=["'']([^"'']+)["''][^>]*>(.*?)</a>')
    foreach ($l in $links) {
        Write-Output ("HREF: " + $l.Groups[1].Value + " | TEXT: " + $l.Groups[2].Value.Trim())
    }
}
