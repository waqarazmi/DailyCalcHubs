$c = Get-Content -Raw "scratch/run_comprehensive_nav_final_qa.ps1"
$c = $c.Replace("`$audit.underlineContent -ne '""'", "`$audit.underlineContent -ne 'none'")
[System.IO.File]::WriteAllText("scratch/run_comprehensive_nav_final_qa.ps1", $c, [System.Text.Encoding]::UTF8)
Write-Output "Fixed assertion in run_comprehensive_nav_final_qa.ps1"
