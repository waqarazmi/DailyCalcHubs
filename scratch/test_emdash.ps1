$emDash = [System.Text.RegularExpressions.Regex]::Unescape("\u2014")
$content = [System.IO.File]::ReadAllText("about/index.html", [System.Text.Encoding]::UTF8)
Write-Output ("Contains em-dash: " + $content.Contains($emDash))
