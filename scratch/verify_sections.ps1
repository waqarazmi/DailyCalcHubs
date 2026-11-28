$path = 'C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\V3_COMPLETE_WEBSITE_GSC_KEYWORD_AND_ON_PAGE_SEO_AUDIT.md'
$lines = Get-Content $path -Encoding UTF8
Write-Output ("Total lines: " + $lines.Count)
$lines | Where-Object { $_ -match '^##\s+' } | ForEach-Object { Write-Output $_ }
