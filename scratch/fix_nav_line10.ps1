$ErrorActionPreference = "Stop"

$lines = [System.IO.File]::ReadAllLines('mobile-nav.js')

$u_aboutAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646 \u0646\u062d\u0646")
$u_descAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0639\u0644\u0648\u0645\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0648\u0627\u0644\u0633\u064a\u0627\u0633\u0627\u062a \u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629")
$u_contactAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u062a\u0635\u0644 \u0628\u0646\u0627")
$u_disclaimerAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0625\u062e\u0644\u0627\u0621 \u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629")
$u_privacyAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0633\u064a\u0627\u0633\u0629 \u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629")
$u_termsAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0634\u0631\u0648\u0637 \u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645")

$replacementAbout = ('{{"key":"about","enTabTitle":"About Us","arTabTitle":"{0}","enTitle":"About Us","arTitle":"{0}","enDesc":"Company information and legal policies","arDesc":"{1}","enHub":"/about/","arHub":"/ar/about/","enTools":[{{"url":"/contact/","title":"Contact & Support"}},{{"url":"/disclaimer/","title":"Disclaimer"}},{{"url":"/privacy-policy/","title":"Privacy Policy"}},{{"url":"/terms/","title":"Terms of Service"}}],"arTools":[{{"url":"/ar/contact/","title":"{2}"}},{{"url":"/ar/disclaimer/","title":"{3}"}},{{"url":"/ar/privacy-policy/","title":"{4}"}},{{"url":"/ar/terms/","title":"{5}"}}]}}]}};' -f $u_aboutAr, $u_descAr, $u_contactAr, $u_disclaimerAr, $u_privacyAr, $u_termsAr)

$idx = $lines[9].IndexOf('{"key":"about"')
if ($idx -lt 0) {
    throw "key:about not found in line 10"
}

$prefix = $lines[9].Substring(0, $idx)
$lines[9] = $prefix + $replacementAbout

$final = [string]::Join("`r`n", $lines)
$utf8Bom = New-Object System.Text.UTF8Encoding($true)
[System.IO.File]::WriteAllText('mobile-nav.js', $final, $utf8Bom)
Write-Output "Successfully updated mobile-nav.js line 10"
