$encNoBom = [System.Text.UTF8Encoding]::new($false)
$encWithBom = [System.Text.UTF8Encoding]::new($true)

function Replace-CookieBlock($filePath, $encoding) {
    $lines = [System.IO.File]::ReadAllLines($filePath, $encoding)
    $startIndex = -1
    $endIndex = -1

    for ($i = 0; $i -lt $lines.Length; $i++) {
        if ($lines[$i] -match 'function initCookieConsent\(\)') {
            # Find the opening <script> before this
            for ($j = $i; $j -ge 0; $j--) {
                if ($lines[$j] -match '^\s*<script>\s*$') {
                    $startIndex = $j
                    break
                }
            }
            # Find the closing </script> after this
            for ($k = $i; $k -lt $lines.Length; $k++) {
                if ($lines[$k] -match '^\s*</script>\s*$') {
                    $endIndex = $k
                    break
                }
            }
            break
        }
    }

    if ($startIndex -ge 0 -and $endIndex -ge 0) {
        Write-Output "$filePath : Found script block at lines $startIndex to $endIndex"
        $newScriptLines = @(
            "  <script>",
            "    function handleCookieChoice(choice) {",
            "      if (window.DailyCalcHubsCookies && typeof window.DailyCalcHubsCookies.choose === 'function') {",
            "        window.DailyCalcHubsCookies.choose(choice);",
            "      } else if (window.DailyCalcHubsConsent && typeof window.DailyCalcHubsConsent.applyConsent === 'function') {",
            "        window.DailyCalcHubsConsent.applyConsent(choice);",
            "      }",
            "    }",
            "  </script>"
        )

        $resultLines = [System.Collections.Generic.List[string]]::new()
        for ($i = 0; $i -lt $startIndex; $i++) {
            $resultLines.Add($lines[$i])
        }
        foreach ($nl in $newScriptLines) {
            $resultLines.Add($nl)
        }
        for ($i = $endIndex + 1; $i -lt $lines.Length; $i++) {
            $resultLines.Add($lines[$i])
        }

        [System.IO.File]::WriteAllLines($filePath, $resultLines, $encoding)
        Write-Output "$filePath : Successfully replaced cookie script block!"
    } else {
        Write-Output "$filePath : Could not locate initCookieConsent script block"
    }
}

Replace-CookieBlock "index.html" $encNoBom
Replace-CookieBlock "ar/index.html" $encWithBom
