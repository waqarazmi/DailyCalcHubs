$file = 'saudi-remittance-calculator/remittance-fee/index.html'
$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $file), [System.Text.Encoding]::UTF8)
$sections = [regex]::Matches($txt, '<section[^>]*class=["'']([^"'']+)["''][^>]*>')
foreach ($s in $sections) {
    Write-Output ("SECTION CLASS: " + $s.Groups[1].Value)
}
