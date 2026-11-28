$content = Get-Content "scratch/report_sections_1_to_17.md" -Raw -Encoding UTF8

$sections = @(1, 7, 11, 13, 14, 16, 17)
foreach ($s in $sections) {
    Write-Output "=== SECTION $s ==="
    if ($content -match "(?s)## $s\..*?(?=\n## |\z)") {
        $secText = $matches[0]
        $secText.Split("`n") | Select-Object -First 20 | ForEach-Object { Write-Output $_ }
    }
}
