[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$pages = Get-Content "scratch/page_complete_seo_audit.json" -Raw -Encoding UTF8 | ConvertFrom-Json | Where-Object { $_.RelPath -ne "404.html" }

Write-Output "Auditing On-Page details for $($pages.Count) canonical pages..."

# 1. Title Tag Audit
Write-Output "`n=== TITLE TAG AUDIT ==="
$dupTitles = $pages | Group-Object Title | Where-Object { $_.Count -gt 1 }
Write-Output "Duplicate Titles count: $($dupTitles.Count)"
if ($dupTitles.Count -gt 0) {
    foreach ($d in $dupTitles) {
        Write-Output "  Title: '$($d.Name)' appears in: $(($d.Group | ForEach-Object { $_.RelPath }) -join ', ')"
    }
}

$shortTitles = $pages | Where-Object { $_.TitleLength -lt 30 }
Write-Output "Short Titles (< 30 chars): $($shortTitles.Count)"
$longTitles = $pages | Where-Object { $_.TitleLength -gt 65 }
Write-Output "Long Titles (> 65 chars): $($longTitles.Count)"

# 2. H1 Audit
Write-Output "`n=== H1 HEADINGS AUDIT ==="
$missingH1 = $pages | Where-Object { -not $_.H1 -or $_.H1 -eq "" }
Write-Output "Pages missing H1: $($missingH1.Count)"
$dupH1 = $pages | Group-Object H1 | Where-Object { $_.Count -gt 1 }
Write-Output "Duplicate H1 count: $($dupH1.Count)"
if ($dupH1.Count -gt 0) {
    foreach ($d in $dupH1) {
        Write-Output "  H1: '$($d.Name)' in: $(($d.Group | ForEach-Object { $_.RelPath }) -join ', ')"
    }
}

# 3. Meta Description Audit
Write-Output "`n=== META DESCRIPTION AUDIT ==="
$missingDesc = $pages | Where-Object { -not $_.MetaDesc -or $_.MetaDesc -eq "" }
Write-Output "Pages missing Meta Description: $($missingDesc.Count)"
$dupDesc = $pages | Group-Object MetaDesc | Where-Object { $_.Count -gt 1 }
Write-Output "Duplicate Meta Descriptions count: $($dupDesc.Count)"
if ($dupDesc.Count -gt 0) {
    foreach ($d in $dupDesc) {
        Write-Output "  Desc: '$($d.Name.Substring(0, [Math]::Min(50, $d.Name.Length)))...' in: $(($d.Group | ForEach-Object { $_.RelPath }) -join ', ')"
    }
}
$shortDesc = $pages | Where-Object { $_.MetaDescLength -lt 70 }
Write-Output "Short Meta Descriptions (< 70 chars): $($shortDesc.Count)"
$longDesc = $pages | Where-Object { $_.MetaDescLength -gt 160 }
Write-Output "Long Meta Descriptions (> 160 chars): $($longDesc.Count)"

# 4. Word Count Audit
Write-Output "`n=== WORD COUNT AUDIT ==="
$thinContent = $pages | Where-Object { $_.WordCount -lt 300 }
Write-Output "Pages with Word Count < 300: $($thinContent.Count)"
if ($thinContent.Count -gt 0) {
    $thinContent | Select-Object RelPath, WordCount | Format-Table -AutoSize
}
$avgWords = ($pages | Measure-Object WordCount -Average).Average
Write-Output "Average Word Count across all canonical pages: $([Math]::Round($avgWords)) words"

# 5. Schema Count Audit
Write-Output "`n=== SCHEMA JSON-LD AUDIT ==="
$noSchema = $pages | Where-Object { $_.SchemaCount -eq 0 }
Write-Output "Pages missing Schema: $($noSchema.Count)"
$avgSchema = ($pages | Measure-Object SchemaCount -Average).Average
Write-Output "Average Schema blocks per page: $([Math]::Round($avgSchema, 1))"
