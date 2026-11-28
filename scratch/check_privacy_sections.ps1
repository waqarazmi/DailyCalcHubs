$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) 'privacy-policy/index.html'), [System.Text.Encoding]::UTF8)

$idx1 = $txt.IndexOf('3. Cookies, Consent Management &')
$idx2 = $txt.IndexOf('8. Saudi Personal Data Protection Law')

if ($idx1 -ge 0) {
    Write-Output "=== SECTION 3 EXCERPT ==="
    $sub = $txt.Substring($idx1, [Math]::Min(1500, $txt.Length - $idx1))
    $clean = [regex]::Replace($sub, '<[^>]+>', ' ')
    $clean = [regex]::Replace($clean, '\s+', ' ')
    Write-Output $clean
}

if ($idx2 -ge 0) {
    Write-Output ""
    Write-Output "=== SECTION 8 EXCERPT ==="
    $sub = $txt.Substring($idx2, [Math]::Min(1500, $txt.Length - $idx2))
    $clean = [regex]::Replace($sub, '<[^>]+>', ' ')
    $clean = [regex]::Replace($clean, '\s+', ' ')
    Write-Output $clean
}
