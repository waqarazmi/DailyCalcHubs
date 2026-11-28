$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) 'saudi-salary-calculator/index.html'), [System.Text.Encoding]::UTF8)
$idx = $txt.IndexOf('<footer')
if ($idx -ge 0) {
    $footer = $txt.Substring($idx, [Math]::Min(1500, $txt.Length - $idx))
    Write-Output $footer
}
