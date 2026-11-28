$file = 'saudi-remittance-calculator/remittance-fee/index.html'
$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $file), [System.Text.Encoding]::UTF8)
$headings = [regex]::Matches($txt, '<h[2-4][^>]*>(.*?)</h[2-4]>')
foreach ($h in $headings) {
    Write-Output ("HEADING: " + $h.Groups[1].Value.Trim())
}
