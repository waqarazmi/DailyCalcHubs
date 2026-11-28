$raw = [System.IO.File]::ReadAllBytes('about/index.html')
$text = [System.Text.Encoding]::UTF8.GetString($raw)
$idx = $text.IndexOf('id="aboutUsDropdown"')
if ($idx -ge 0) {
    Write-Output $text.Substring($idx - 50, 1400)
}
