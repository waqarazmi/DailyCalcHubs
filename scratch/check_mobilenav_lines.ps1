$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) 'mobile-nav.js'), [System.Text.Encoding]::UTF8)
$lines = $txt -split "`n"
for ($i = 0; $i -lt $lines.Length; $i++) {
    if ($lines[$i] -match 'popstate|fetch|navigation|history') {
        Write-Output ("Line " + ($i + 1) + ": " + $lines[$i].Trim())
    }
}
