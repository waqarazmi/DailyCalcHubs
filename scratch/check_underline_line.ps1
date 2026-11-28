$lines = Get-Content "scratch/run_comprehensive_nav_final_qa.ps1"
for ($i = 215; $i -lt 240; $i++) {
    Write-Output "$($i+1): $($lines[$i])"
}
