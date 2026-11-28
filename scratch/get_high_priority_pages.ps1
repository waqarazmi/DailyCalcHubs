$report = 'C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\V3_COMPLETE_WEBSITE_GSC_KEYWORD_AND_ON_PAGE_SEO_AUDIT.md'
$lines = Get-Content $report -Encoding UTF8
$inSection13 = $false
foreach ($l in $lines) {
    if ($l -match '^## 13\.') { $inSection13 = $true }
    elseif ($l -match '^## 14\.') { $inSection13 = $false }
    if ($inSection13) { Write-Output $l }
}
