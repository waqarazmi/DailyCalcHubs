$raw = [System.IO.File]::ReadAllBytes('ar/about/index.html')
$text = [System.Text.Encoding]::UTF8.GetString($raw)
$linesWithCr = 0
$linesNoCr = 0
$idx = 0
while ($true) {
    $next = $text.IndexOf("`n", $idx)
    if ($next -lt 0) { break }
    if ($next -gt 0 -and $text[$next - 1] -eq "`r") {
        $linesWithCr++
    } else {
        $linesNoCr++
    }
    $idx = $next + 1
}
Write-Output ("ar/about/index.html -> CRLF: {0}, LF: {1}" -f $linesWithCr, $linesNoCr)
