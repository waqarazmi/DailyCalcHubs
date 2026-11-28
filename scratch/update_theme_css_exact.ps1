$filePath = "theme.css"
$bytes = [System.IO.File]::ReadAllBytes($filePath)
$text = [System.Text.Encoding]::UTF8.GetString($bytes)

$target1 = "color: #0284c7 !important;`r`n}"
$replacement1 = "color: #0284c7 !important;`r`n}`r`n.about-hub-link.active::after {`r`n  content: '' !important;`r`n  position: absolute !important;`r`n  bottom: -4px !important;`r`n  left: 0 !important;`r`n  width: 100% !important;`r`n  height: 3px !important;`r`n  background: #0284c7 !important;`r`n  border-radius: 2px !important;`r`n}"

# We want the exact block around line 5768:
$targetBlock = @'
.about-hub-link.active,
#aboutUsDropdown.active .about-hub-link,
#aboutUsDropdown.active .about-arrow-btn,
.about-hub-link:hover,
.about-arrow-btn:hover {
  color: #0284c7 !important;
}
'@.Replace("`r`n", "`n").Replace("`n", "`r`n")

$replacementBlock = @'
.about-hub-link.active,
#aboutUsDropdown.active .about-hub-link,
#aboutUsDropdown.active .about-arrow-btn,
.about-hub-link:hover,
.about-arrow-btn:hover {
  color: #0284c7 !important;
}
.about-hub-link.active::after {
  content: '' !important;
  position: absolute !important;
  bottom: -4px !important;
  left: 0 !important;
  width: 100% !important;
  height: 3px !important;
  background: #0284c7 !important;
  border-radius: 2px !important;
}
'@.Replace("`r`n", "`n").Replace("`n", "`r`n")

$targetDarkBlock = @'
html[data-theme="dark"] .about-hub-link.active,
html[data-theme="dark"] #aboutUsDropdown.active .about-hub-link,
html[data-theme="dark"] #aboutUsDropdown.active .about-arrow-btn,
html[data-theme="dark"] .about-hub-link:hover,
html[data-theme="dark"] .about-arrow-btn:hover {
  color: #38bdf8 !important;
}
'@.Replace("`r`n", "`n").Replace("`n", "`r`n")

$replacementDarkBlock = @'
html[data-theme="dark"] .about-hub-link.active,
html[data-theme="dark"] #aboutUsDropdown.active .about-hub-link,
html[data-theme="dark"] #aboutUsDropdown.active .about-arrow-btn,
html[data-theme="dark"] .about-hub-link:hover,
html[data-theme="dark"] .about-arrow-btn:hover {
  color: #38bdf8 !important;
}
html[data-theme="dark"] .about-hub-link.active::after {
  background: #38bdf8 !important;
}
'@.Replace("`r`n", "`n").Replace("`n", "`r`n")

if (-not $text.Contains($targetBlock)) {
    Write-Error "targetBlock not found in theme.css"
    exit 1
}
if (-not $text.Contains($targetDarkBlock)) {
    Write-Error "targetDarkBlock not found in theme.css"
    exit 1
}

$text = $text.Replace($targetBlock, $replacementBlock)
$text = $text.Replace($targetDarkBlock, $replacementDarkBlock)

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($filePath, $text, $utf8NoBom)
Write-Output "Successfully updated theme.css cleanly"
