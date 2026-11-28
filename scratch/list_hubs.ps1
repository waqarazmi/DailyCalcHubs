$repoData = Get-Content "scratch/repo_html_inventory.json" -Raw -Encoding UTF8 | ConvertFrom-Json | Where-Object { $_.RelPath -ne "404.html" }
$hubs = $repoData | Where-Object { $_.RelPath -match '^[a-z0-9\-]+/index\.html$' -and $_.RelPath -notmatch '^(about|contact|privacy-policy|terms)/' }
Write-Output "=== 9 CATEGORY HUBS ==="
$hubs | ForEach-Object {
    $hubSlug = $_.RelPath.Replace('/index.html', '')
    $childCount = ($repoData | Where-Object { $_.RelPath -like "$hubSlug/*" -and $_.RelPath -ne "$hubSlug/index.html" }).Count
    Write-Output "$($_.Canonical) (Children: $childCount) | Title: $($_.Title)"
}
