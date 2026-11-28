$path = "theme.css"
$text = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)
$normalized = $text.Replace("`r`n", "`n").Replace("`n", "`r`n")
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($path, $normalized, $utf8NoBom)
Write-Host "Normalized CRLF in theme.css"
