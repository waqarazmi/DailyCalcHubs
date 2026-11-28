$raw = [System.IO.File]::ReadAllBytes('about/index.html')
$text = [System.Text.Encoding]::UTF8.GetString($raw)
$snippet = '<span class="mega-cat-tab-title">Company</span>' + "`n" + '            <span class="mega-cat-tab-count">5</span>'
Write-Output ("Contains snippet: {0}" -f $text.Contains($snippet))
