$j = Get-Content 'C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\live_production_iqama_lang_results.json' | ConvertFrom-Json
for ($i = 0; $i -lt $j.Count; $i++) {
    Write-Host "Index $i : $($j[$i].Suite) Target: $($j[$i].TargetDuration)"
    Write-Host "   InitialHref: $($j[$i].InitialHeaderHref)"
    Write-Host "   DestUrl: $($j[$i].DestUrl)"
    Write-Host "   DestSearch: $($j[$i].DestSearch)"
    Write-Host "   DestSel: $($j[$i].DestSelectedDuration)"
    Write-Host "   DestTotal: $($j[$i].DestGrandTotal)"
    Write-Host "   Passed: $($j[$i].Passed)"
}
