$raw = [System.IO.File]::ReadAllBytes('about/index.html')
$text = [System.Text.Encoding]::UTF8.GetString($raw)
$idx = $text.IndexOf('id="panel-about"')
if ($idx -ge 0) {
    Write-Output $text.Substring($idx + 350, 300)
}
