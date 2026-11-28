$workspace = (Get-Location).Path
$allIndexFiles = Get-ChildItem -Path $workspace -Recurse -Filter "index.html" | Where-Object {
    $_.FullName -notmatch '\\DailyCalcHubs_Live\\scratch\\' -and $_.FullName -notmatch '\\\.git\\'
}

Write-Output "Total index.html files found: $($allIndexFiles.Count)"
$inventory = @()

foreach ($f in $allIndexFiles) {
    $rel = $f.FullName.Substring($workspace.Length).Replace('\', '/').TrimStart('/')
    $inventory += $rel
}

$inventory | Sort-Object | Out-File -Encoding UTF8 "scratch/all_index_pages.txt"
Write-Output "Saved to scratch/all_index_pages.txt"
