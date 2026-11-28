$file = "C:\Users\HP\.gemini\antigravity\scratch\DailyCalcHubs_Live\ar\saudi-iqama-calculator\index.html"
$lines = Get-Content -Path $file -Encoding UTF8
for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match "calc-status-badge") {
        Write-Output ("Line " + ($i + 1) + ": " + $lines[$i])
        for ($j = [Math]::Max(0, $i - 10); $j -le [Math]::Min($lines.Count - 1, $i + 15); $j++) {
            Write-Output ("  [$($j+1)] " + $lines[$j])
        }
    }
}
