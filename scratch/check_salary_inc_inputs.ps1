$file = 'saudi-salary-calculator/salary-increment/index.html'
$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $file), [System.Text.Encoding]::UTF8)
$inputs = [regex]::Matches($txt, '(?s)<label[^>]*>.*?</label>')
foreach ($l in $inputs) {
    if ($l.Value -match 'type|Percentage|Fixed|Raise|Mode') {
        Write-Output ($l.Value.Replace("`n", " ").Replace("`r", ""))
    }
}
