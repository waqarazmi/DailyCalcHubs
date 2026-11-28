$path = "theme.css"
$content = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)

# Target 1: Add Light Mode .nav-dropdown-btn:focus-visible after line 3150
$target1 = @"
.nav-dropdown-btn:hover,
.nav-dropdown-item.active .nav-dropdown-btn,
.nav-dropdown-item:focus-within .nav-dropdown-btn {
  color: #0284c7 !important;
  background: #f1f5f9 !important;
}
"@

$replacement1 = @"
.nav-dropdown-btn:hover,
.nav-dropdown-item.active .nav-dropdown-btn,
.nav-dropdown-item:focus-within .nav-dropdown-btn {
  color: #0284c7 !important;
  background: #f1f5f9 !important;
}

.nav-dropdown-btn:focus-visible {
  outline: 2px solid #0284c7 !important;
  outline-offset: 1px !important;
}
"@

# Target 2: Extend Dark Mode rules for .nav-dropdown-btn
$target2 = @"
html[data-theme="dark"] .nav-dropdown-btn:hover,
html[data-theme="dark"] .nav-dropdown-item.active .nav-dropdown-btn {
  color: #38bdf8 !important;
  background: #1e293b !important;
}
"@

$replacement2 = @"
html[data-theme="dark"] .nav-dropdown-btn:hover,
html[data-theme="dark"] .nav-dropdown-item.active .nav-dropdown-btn,
html[data-theme="dark"] .nav-dropdown-item:focus-within .nav-dropdown-btn,
html[data-theme="dark"] .nav-dropdown-btn:focus {
  color: #38bdf8 !important;
  background: #1e293b !important;
}

html[data-theme="dark"] .nav-dropdown-btn:focus-visible {
  outline-color: #38bdf8 !important;
}
"@

# Target 3: About Us disclosure arrow clean inheritance
$target3 = @"
.about-arrow-btn {
  display: inline-flex !important;
  align-items: center !important;
  justify-content: center !important;
  padding: 8px 10px 8px 4px !important;
  background: transparent !important;
  border: none !important;
  cursor: pointer !important;
  color: #334155 !important;
  border-radius: 0 8px 8px 0 !important;
  transition: color 0.15s ease, transform 0.2s ease !important;
}
"@

$replacement3 = @"
.about-arrow-btn {
  display: inline-flex !important;
  align-items: center !important;
  justify-content: center !important;
  padding: 8px 10px 8px 4px !important;
  background: transparent !important;
  border: none !important;
  cursor: pointer !important;
  color: #334155 !important;
  border-radius: 0 8px 8px 0 !important;
  transition: color 0.15s ease, transform 0.2s ease !important;
}
#aboutUsDropdown .about-arrow-btn:focus-within,
#aboutUsDropdown .about-arrow-btn:focus {
  background: transparent !important;
}
"@

# Normalize CRLF
$target1 = $target1.Replace("`r`n", "`n").Replace("`n", "`r`n")
$replacement1 = $replacement1.Replace("`r`n", "`n").Replace("`r`n", "`r`n")
$target2 = $target2.Replace("`r`n", "`n").Replace("`n", "`r`n")
$replacement2 = $replacement2.Replace("`r`n", "`n").Replace("`r`n", "`r`n")
$target3 = $target3.Replace("`r`n", "`n").Replace("`n", "`r`n")
$replacement3 = $replacement3.Replace("`r`n", "`n").Replace("`r`n", "`r`n")

if (-not $content.Contains($target1)) {
    throw "Target 1 not found in theme.css"
}
if (-not $content.Contains($target2)) {
    throw "Target 2 not found in theme.css"
}
if (-not $content.Contains($target3)) {
    throw "Target 3 not found in theme.css"
}

$newContent = $content.Replace($target1, $replacement1).Replace($target2, $replacement2).Replace($target3, $replacement3)

# Write without BOM using UTF8Encoding($false)
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($path, $newContent, $utf8NoBom)
Write-Host "Successfully applied all 3 corrections to theme.css"
