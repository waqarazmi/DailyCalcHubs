$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) 'saudi-salary-calculator/index.html'), [System.Text.Encoding]::UTF8)
$idx = $txt.IndexOf('footer-bottom')
if ($idx -ge 0) {
    Write-Output ($txt.Substring($idx - 100, [Math]::Min(800, $txt.Length - $idx + 100)))
} else {
    $idxEnd = $txt.IndexOf('</footer>')
    Write-Output ($txt.Substring($idxEnd - 400, 450))
}
