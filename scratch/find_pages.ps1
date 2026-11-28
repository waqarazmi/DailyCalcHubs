$pages = Get-ChildItem -Recurse -Filter "index.html" | ForEach-Object {
    $rel = $_.FullName.Substring((Get-Location).Path.Length).Replace("\", "/")
    $rel
}
$pages | Sort-Object | Out-File -FilePath "scratch/all_pages.txt" -Encoding utf8
Write-Output "Total pages found: $($pages.Count)"
$pages | Where-Object { $_ -like "*iqama*" }
