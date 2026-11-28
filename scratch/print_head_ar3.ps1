$enc = [System.Text.UTF8Encoding]::new($true)
$text = [System.IO.File]::ReadAllText('ar/index.html', $enc)
$idx = $text.IndexOf("Google Consent Mode v2 Default State")
Write-Output "Substring: $($text.Substring($idx + 200, 200))"
