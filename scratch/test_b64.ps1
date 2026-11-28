$b64 = "2LnZhiDYp9mE2YXZhti12Kk=" # "عن المنصة" in base64 UTF8
$text = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($b64))
Write-Output ("Base64 decoded: " + $text)
