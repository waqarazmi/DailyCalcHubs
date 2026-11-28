$bytes = [System.IO.File]::ReadAllBytes('index.html')
$text = [System.Text.Encoding]::UTF8.GetString($bytes)
$idx = $text.IndexOf("function initCookieConsent")
Write-Output "Index: $idx"
if ($idx -ge 0) {
    for ($i = $idx - 30; $i -lt $idx + 60; $i++) {
        $c = [char]$bytes[$i]
        $b = $bytes[$i]
        Write-Output "${i} : ${b} ('${c}')"
    }
}
