$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) 'index.html'), [System.Text.Encoding]::UTF8)
$lines = $txt -split "`n"
for ($i = 0; $i -lt $lines.Length; $i++) {
    if ($lines[$i] -match 'handleCookieChoice') {
        $start = [Math]::Max(0, $i - 5)
        $end = [Math]::Min($lines.Length - 1, $i + 35)
        for ($j = $start; $j -le $end; $j++) {
            Write-Output (($j + 1).ToString().PadLeft(4) + ": " + $lines[$j])
        }
        break
    }
}
