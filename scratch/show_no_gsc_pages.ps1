$comparison = Get-Content "scratch/pages_audit_comparison.json" -Raw -Encoding UTF8 | ConvertFrom-Json
Write-Output "=== 32 ACTIVE CANONICAL PAGES WITHOUT GSC DATA ==="
$comparison.CanonicalsWithoutGsc | ForEach-Object { Write-Output $_ }
