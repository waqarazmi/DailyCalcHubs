# Discover all index.html files in the repository
$files = Get-ChildItem -Path . -Recurse -Filter "index.html" | Where-Object {
    $_.FullName -notmatch '\\scratch\\' -and $_.FullName -notmatch '\\\.git\\'
}

Write-Output "Found $($files.Count) index.html files:"
foreach ($f in $files) {
    $rel = $f.FullName.Substring((Get-Location).Path.Length).Replace('\', '/').TrimStart('/')
    Write-Output $rel
}
