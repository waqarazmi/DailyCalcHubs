$lines = Get-Content -Path "contact/index.html" -Encoding UTF8
for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match 'class="mobile-accordion-item" data-cat="remittance"') {
        for ($j = [Math]::Max(0, $i - 2); $j -le [Math]::Min($lines.Count - 1, $i + 30); $j++) {
            Write-Output ("  [$($j+1)] " + $lines[$j])
        }
        break
    }
}
