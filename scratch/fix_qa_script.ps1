$ErrorActionPreference = "Stop"

$text = [System.IO.File]::ReadAllText('scratch/run_local_nav_correction_qa.ps1', [System.Text.Encoding]::UTF8)
$text = $text.Replace('>>> QA STATUS: PASS — ALL CRITERIA MET WITH 100% PRECISION <<<', '=== QA STATUS: PASS - ALL CRITERIA MET WITH 100% PRECISION ===')
$text = $text.Replace('>>> QA STATUS: FAIL — SOME ASSERTIONS FAILED <<<', '=== QA STATUS: FAIL - SOME ASSERTIONS FAILED ===')

$utf8Bom = New-Object System.Text.UTF8Encoding($true)
[System.IO.File]::WriteAllText('scratch/run_local_nav_correction_qa.ps1', $text, $utf8Bom)
