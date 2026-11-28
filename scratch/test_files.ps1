$files = Get-ChildItem -Path . -Recurse -Filter '*.html'
Write-Output "Total files: $($files.Count)"
$files | Select-Object -First 5 | ForEach-Object { Write-Output $_.FullName }
