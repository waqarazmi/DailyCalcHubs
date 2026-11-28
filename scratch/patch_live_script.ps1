$ErrorActionPreference = "Stop"

$text = [System.IO.File]::ReadAllText('scratch/live_production_verify_nav_correction.ps1', [System.Text.Encoding]::UTF8)

# 1. Use unescape for comparison
$oldAssert = 'if ($arAudit.hubLinkText -ne "من نحن")'
$newAssert = '$u_expectedAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646 \u0646\u062d\u0646")' + "`r`n    " + 'if ($arAudit.hubLinkText -ne $u_expectedAr)'

$text = $text.Replace($oldAssert, $newAssert)

# 2. Fix the URL loop
$oldUrlTest = '$resp = Invoke-WebRequest -Uri "$u?v=$([System.Guid]::NewGuid().ToString(''N''))" -UseBasicParsing -TimeoutSec 10'
$newUrlTest = '$guid = [System.Guid]::NewGuid().ToString("N")' + "`r`n            " + '$testUri = $u + "?v=" + $guid' + "`r`n            " + '$resp = Invoke-WebRequest -Uri $testUri -UseBasicParsing -TimeoutSec 10'

$text = $text.Replace($oldUrlTest, $newUrlTest)

$utf8Bom = New-Object System.Text.UTF8Encoding($true)
[System.IO.File]::WriteAllText('scratch/live_production_verify_nav_correction.ps1', $text, $utf8Bom)
Write-Output "Successfully patched live_production_verify_nav_correction.ps1"
