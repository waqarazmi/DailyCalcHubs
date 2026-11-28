$bytes = [System.IO.File]::ReadAllBytes("mobile-nav.js")
$text = [System.Text.Encoding]::UTF8.GetString($bytes)

if ($text -match '(?s)(/ar/contact/.*?"title":.*?[,\}])') {
    Write-Output "Matched: $($matches[1])"
}
