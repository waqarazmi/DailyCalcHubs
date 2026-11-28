$filePath = "saudi-remittance-calculator\remittance-fee\index.html"
$content = [System.IO.File]::ReadAllText($filePath, [System.Text.Encoding]::UTF8)
$content = $content.Replace("                <div class=""form-group"">", "        <div class=""form-group"">")
$content = $content.Replace("METHOD</div>`r`n            `r`n", "METHOD</div>`r`n`r`n")
$content = $content.Replace("METHOD</div>`n            `n", "METHOD</div>`n`n")
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($filePath, $content, $utf8NoBom)
Write-Output "Cleaned up"
