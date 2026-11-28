$sitemapXml = [xml](Get-Content "sitemap.xml" -Encoding UTF8)
$sitemapUrls = $sitemapXml.urlset.url.loc | ForEach-Object { $_.Trim() }

$repoData = Get-Content "scratch/repo_html_inventory.json" -Raw -Encoding UTF8 | ConvertFrom-Json

$canonicals = $repoData | ForEach-Object { $_.Canonical } | Where-Object { $_ -ne "" }

Write-Output "Sitemap URLs count: $($sitemapUrls.Count)"
Write-Output "Repo HTML Canonical URLs count: $($canonicals.Count)"

# Check if any sitemap URL is not in repo canonicals
$missingInRepo = $sitemapUrls | Where-Object { $canonicals -notcontains $_ }
Write-Output "Sitemap URLs missing in Repo: $($missingInRepo.Count)"
if ($missingInRepo.Count -gt 0) {
    $missingInRepo | ForEach-Object { Write-Output "  Missing: $_" }
}

# Check if any repo canonical is not in sitemap
$missingInSitemap = $canonicals | Where-Object { $sitemapUrls -notcontains $_ }
Write-Output "Repo Canonicals missing in Sitemap: $($missingInSitemap.Count)"
if ($missingInSitemap.Count -gt 0) {
    $missingInSitemap | ForEach-Object { Write-Output "  Missing: $_" }
}

# Check 404.html canonical
$page404 = $repoData | Where-Object { $_.RelPath -eq "404.html" }
Write-Output "404.html details:"
$page404 | Format-List
