$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) 'worker.js'), [System.Text.Encoding]::UTF8)
$lines = $txt -split "`n"
for ($i = 0; $i -lt $lines.Length; $i++) {
    if ($lines[$i] -match 'analytics|cookie|consent|cf|country|geo|gtag|header') {
        Write-Output ("Line " + ($i + 1) + ": " + $lines[$i])
    }
}
