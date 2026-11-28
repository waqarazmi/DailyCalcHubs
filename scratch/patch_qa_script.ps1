$content = Get-Content -Raw "scratch/run_comprehensive_nav_final_qa.ps1"
$content = $content.Replace('Write-Output "`n>>> COMPREHENSIVE LOCAL QA: 100% PASS — ALL 10 PAGES CONFIRMED ACTIVE UNDERLINE & CORRECT LABELS <<<"', 'Write-Output "QA STATUS: PASS - ALL 10 PAGES CONFIRMED"')
$content = $content.Replace('Write-Output "`n>>> COMPREHENSIVE LOCAL QA: FAIL — ONE OR MORE ASSERTIONS FAILED <<<"', 'Write-Output "QA STATUS: FAIL - ONE OR MORE ASSERTIONS FAILED"')
[System.IO.File]::WriteAllText("scratch/run_comprehensive_nav_final_qa.ps1", $content, [System.Text.Encoding]::UTF8)
Write-Output "Patched successfully"
