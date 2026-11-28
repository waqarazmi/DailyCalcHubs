$scratchDir = Join-Path (Get-Location) "scratch"
$files = Get-ChildItem -Recurse -Filter "*.html" | Where-Object { 
    (-not $_.FullName.StartsWith($scratchDir)) -and ($_.Name -ne "404.html") -and ($_.Name -ne "index.html" -or ($_.FullName -notmatch "Live\\index.html" -and $_.FullName -notmatch "Live\\ar\\index.html"))
}

$oldBlocks = @{}

foreach ($f in $files) {
    $c = [System.IO.File]::ReadAllText($f.FullName)
    if ($c -match '(?s)(<!-- Google Consent Mode v2 Default State -->.*?gtag\(''consent'', ''default''.*?\}\);)') {
        $block = $matches[1]
        if (-not $oldBlocks.ContainsKey($block)) {
            $oldBlocks[$block] = 0
        }
        $oldBlocks[$block]++
    } else {
        Write-Output "Did not match in $($f.FullName)"
    }
}

Write-Output "Distinct old head blocks:"
$i = 1
foreach ($k in $oldBlocks.Keys) {
    Write-Output "=== Block Variant $i (Count: $($oldBlocks[$k])) ==="
    Write-Output $k
    $i++
}
