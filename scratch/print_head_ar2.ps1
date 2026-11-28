$enc = [System.Text.UTF8Encoding]::new($true)
$text = [System.IO.File]::ReadAllText('ar/index.html', $enc)
$idx = $text.IndexOf("Google Consent Mode v2 Default State")
Write-Output "Length: $($text.Length)"
Write-Output "Substring: $($text.Substring($idx - 10, 320))"
