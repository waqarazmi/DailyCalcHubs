$arHub = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646\u0020\u0646\u062d\u0646")
$arLabel = [System.Text.RegularExpressions.Regex]::Unescape("\u0641\u062a\u062d\u0020\u0642\u0627\u0626\u0645\u0629\u0020\u0645\u0646\u0020\u0646\u062d\u0646")
$arContact = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u062a\u0648\u0627\u0635\u0644\u0020\u0648\u0627\u0644\u062f\u0639\u0645")

Write-Output "arHub: $arHub"
Write-Output "arLabel: $arLabel"
Write-Output "arContact: $arContact"
