$files = git ls-files '*.html'
Write-Output ("Total HTML files: " + $files.Count)

$en = @()
$ar = @()
foreach ($f in $files) {
    if ($f -match '^ar/') { $ar += $f } else { $en += $f }
}
Write-Output ("English HTML files: " + $en.Count)
Write-Output ("Arabic HTML files: " + $ar.Count)
