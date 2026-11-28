$ErrorActionPreference = "Stop"

$u_aboutAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0646 \u0646\u062d\u0646")
$u_contactAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u062a\u0635\u0644 \u0628\u0646\u0627")
$u_disclaimerAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0625\u062e\u0644\u0627\u0621 \u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629")
$u_privacyAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0633\u064a\u0627\u0633\u0629 \u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629")
$u_termsAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0634\u0631\u0648\u0637 \u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645")
$u_descAr = [System.Text.RegularExpressions.Regex]::Unescape("\u0645\u0639\u0644\u0648\u0645\u0627\u062a \u0627\u0644\u0634\u0631\u0643\u0629 \u0648\u0627\u0644\u0633\u064a\u0627\u0633\u0627\u062a \u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629")

$lines = [System.IO.File]::ReadAllLines('navigation-data.json')

$firstPart = $lines[0..547]

$newPart = @(
'                       {',
'                           "key":  "about",',
'                           "enTabTitle":  "About Us",',
('                           "arTabTitle":  "{0}",' -f $u_aboutAr),
'                           "enTitle":  "About Us",',
('                           "arTitle":  "{0}",' -f $u_aboutAr),
'                           "enDesc":  "Company information and legal policies",',
('                           "arDesc":  "{0}",' -f $u_descAr),
'                           "enHub":  "/about/",',
'                           "arHub":  "/ar/about/",',
'                           "enTools":  [',
'                                           {',
'                                               "url":  "/contact/",',
'                                               "title":  "Contact & Support"',
'                                           },',
'                                           {',
'                                               "url":  "/disclaimer/",',
'                                               "title":  "Disclaimer"',
'                                           },',
'                                           {',
'                                               "url":  "/privacy-policy/",',
'                                               "title":  "Privacy Policy"',
'                                           },',
'                                           {',
'                                               "url":  "/terms/",',
'                                               "title":  "Terms of Service"',
'                                           }',
'                                       ],',
'                           "arTools":  [',
'                                           {',
'                                               "url":  "/ar/contact/",',
('                                               "title":  "{0}"' -f $u_contactAr),
'                                           },',
'                                           {',
'                                               "url":  "/ar/disclaimer/",',
('                                               "title":  "{0}"' -f $u_disclaimerAr),
'                                           },',
'                                           {',
'                                               "url":  "/ar/privacy-policy/",',
('                                               "title":  "{0}"' -f $u_privacyAr),
'                                           },',
'                                           {',
'                                               "url":  "/ar/terms/",',
('                                               "title":  "{0}"' -f $u_termsAr),
'                                           }',
'                                       ]',
'                       }',
'                   ]',
'}'
)

$allLines = $firstPart + $newPart
$content = [string]::Join("`r`n", $allLines)

$utf8Bom = New-Object System.Text.UTF8Encoding($true)
[System.IO.File]::WriteAllText('navigation-data.json', $content, $utf8Bom)
Write-Output "Successfully updated navigation-data.json with exact 4 items and About Us/من نحن titles."
