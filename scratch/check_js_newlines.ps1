$bytes = [System.IO.File]::ReadAllBytes("mobile-nav.js")
$text = [System.Text.Encoding]::UTF8.GetString($bytes)

if ($text -match 'hubText\s*=\s*isAr\s*\?\s*([^\r\n]+)') {
    Write-Output "hubText line: $($matches[0])"
} else {
    Write-Output "hubText has newline!"
}

if ($text -match 'textContent\s*=\s*([^\r\n]+);') {
    Write-Output "textContent line: $($matches[0])"
}
