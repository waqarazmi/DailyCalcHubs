[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$reportPath = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\V3_COMPLETE_WEBSITE_GSC_KEYWORD_AND_ON_PAGE_SEO_AUDIT.md"

$mainBody = [System.IO.File]::ReadAllText("scratch/report_sections_1_to_17.md", [System.Text.Encoding]::UTF8)
$tableGscPages = [System.IO.File]::ReadAllText("scratch/table_all_107_gsc_pages.md", [System.Text.Encoding]::UTF8)
$tableQueries = [System.IO.File]::ReadAllText("scratch/table_all_235_queries.md", [System.Text.Encoding]::UTF8)
$tableCanonicals = [System.IO.File]::ReadAllText("scratch/table_all_128_canonicals.md", [System.Text.Encoding]::UTF8)

$sb = [System.Text.StringBuilder]::new()
$sb.Append($mainBody) | Out-Null
$sb.AppendLine() | Out-Null
$sb.AppendLine("## APPENDIX A: Complete Matrix of All 107 GSC Reported Pages") | Out-Null
$sb.AppendLine() | Out-Null
$sb.Append($tableGscPages) | Out-Null
$sb.AppendLine() | Out-Null
$sb.AppendLine("---") | Out-Null
$sb.AppendLine() | Out-Null
$sb.AppendLine("## APPENDIX B: Complete Matrix of All 235 GSC Search Queries") | Out-Null
$sb.AppendLine() | Out-Null
$sb.Append($tableQueries) | Out-Null
$sb.AppendLine() | Out-Null
$sb.AppendLine("---") | Out-Null
$sb.AppendLine() | Out-Null
$sb.AppendLine("## APPENDIX C: Complete Canonical Page Inventory (128 Pages + Error Page)") | Out-Null
$sb.AppendLine() | Out-Null
$sb.Append($tableCanonicals) | Out-Null

[System.IO.File]::WriteAllText($reportPath, $sb.ToString(), [System.Text.Encoding]::UTF8)

Write-Output "Successfully assembled full artifact!"
Write-Output "Artifact path: $reportPath"
Write-Output "Artifact size: $((Get-Item $reportPath).Length) bytes"
