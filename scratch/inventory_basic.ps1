$sitemapXml = [xml](Get-Content "sitemap.xml" -Encoding UTF8)
$sitemapUrls = $sitemapXml.urlset.url.loc | ForEach-Object { $_.Trim() }

Write-Output "Total URLs in sitemap.xml: $($sitemapUrls.Count)"

# Inventory all HTML files in repository (excluding scratch, .git, etc.)
$htmlFiles = Get-ChildItem -Recurse -Filter "*.html" | Where-Object { 
    $_.FullName -notmatch "\\scratch\\" -and 
    $_.FullName -notmatch "\\\.git\\" 
}

Write-Output "Total HTML files in repository: $($htmlFiles.Count)"

# Let's inspect robots.txt
if (Test-Path "robots.txt") {
    Write-Output "`n=== ROBOTS.TXT ==="
    Get-Content "robots.txt"
}
