$pages = Get-Content "scratch/page_complete_seo_audit.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$noSchema = $pages | Where-Object { $_.SchemaCount -eq 0 }
Write-Output "=== 11 PAGES MISSING SCHEMA ==="
$noSchema | Select-Object RelPath, Title | Format-Table -AutoSize
