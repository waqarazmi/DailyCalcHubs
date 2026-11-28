$bytes = [System.IO.File]::ReadAllBytes('ar/index.html')
$text = [System.Text.Encoding]::UTF8.GetString($bytes)
$idx = $text.IndexOf("Google Consent Mode v2 Default State")
for ($i = $idx; $i -lt $idx + 350; $i++) {
    $c = [char]$bytes[$i]
    $b = $bytes[$i]
    Write-Host -NoNewline "$c"
}
Write-Host ""
