$unescaped = [System.Text.RegularExpressions.Regex]::Unescape("\u0639\u0646 \u0627\u0644\u0645\u0646\u0635\u0629")
Write-Output ("Unescaped: " + $unescaped)
