$lines = [System.IO.File]::ReadAllLines("theme.css")
$l6645 = $lines[6644]
Write-Output "Line length: $($l6645.Length)"
for ($i = 0; $i -lt $l6645.Length; $i++) {
    Write-Output "Char $i : $($l6645[$i]) : $([int][char]$l6645[$i])"
}
