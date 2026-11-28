$scratchDir = Join-Path (Get-Location) "scratch"
$files = Get-ChildItem -Recurse -Filter "*.html" | Where-Object { 
    (-not $_.FullName.StartsWith($scratchDir)) -and ($_.Name -ne "404.html") 
}
Write-Output "Total HTML files found: $($files.Count)"

$withoutCount = 0
$withCount = 0
$noDivCount = 0

foreach ($f in $files) {
    $c = [System.IO.File]::ReadAllText($f.FullName)
    if ($c -match '<div class="footer-legal-links">([\s\S]*?)</div>') {
        $content = $matches[1]
        if ($content -match 'cookie-settings') {
            $withCount++
        } else {
            $withoutCount++
            if ($withoutCount -le 3) {
                Write-Output "File: $($f.FullName)"
                Write-Output "Snippet:`r`n$content"
                Write-Output "-------------------------"
            }
        }
    } else {
        $noDivCount++
        Write-Output "No footer-legal-links div in: $($f.FullName)"
    }
}

Write-Output "With cookie-settings: $withCount"
Write-Output "Without cookie-settings: $withoutCount"
Write-Output "No footer-legal-links div: $noDivCount"
