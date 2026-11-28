$enc = [System.Text.UTF8Encoding]::new($false)
$text = [System.IO.File]::ReadAllText('index.html', $enc)

$target = "  <script>`r`n    function initCookieConsent() {"
if ($text.Contains($target)) {
    Write-Output "Found target with CRLF!"
} else {
    Write-Output "Target not found with CRLF"
}
