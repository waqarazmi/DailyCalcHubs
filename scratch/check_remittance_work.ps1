$file = 'saudi-remittance-calculator/remittance-fee/index.html'
$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $file), [System.Text.Encoding]::UTF8)

$idx = $txt.IndexOf('How Remittance Fees and Taxes Work in Saudi Arabia')
if ($idx -ge 0) {
    $sub = $txt.Substring($idx, [Math]::Min(2500, $txt.Length - $idx))
    $clean = [regex]::Replace($sub, '<[^>]+>', ' ')
    $clean = [regex]::Replace($clean, '\s+', ' ')
    Write-Output ($clean)
}
