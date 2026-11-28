$out = git show e6aedc2~1:ar/about/index.html
$lines = $out -split "`r?`n"
for ($i = 0; $i -lt $lines.Length; $i++) {
    if ($lines[$i] -match 'class="breadcrumbs-wrap"') {
        Write-Output ("Breadcrumbs around line {0}:" -f $i)
        for ($j = $i; $j -le $i + 15; $j++) {
            Write-Output $lines[$j]
        }
        break
    }
}
