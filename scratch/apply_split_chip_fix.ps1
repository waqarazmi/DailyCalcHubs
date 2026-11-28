$themePath = "theme.css"
$content = [System.IO.File]::ReadAllText($themePath)

$target = @"
/* Issue A: English Travel Preset Controls (8 Preset Buttons in Vacation Tab) */
html[data-theme="dark"] #tabContentTrip .mini-chip-btn {
  background: #1a233a !important;
  border: 1px solid #334155 !important;
  color: #cbd5e1 !important;
}

html[data-theme="dark"] #tabContentTrip .mini-chip-btn:hover {
  background: #e11d48 !important;
  border-color: #e11d48 !important;
  color: #ffffff !important;
}

html[data-theme="dark"] #tabContentTrip .mini-chip-btn.active {
  background: #e11d48 !important;
  border-color: #e11d48 !important;
  color: #ffffff !important;
}

html[data-theme="dark"] #tabContentTrip .mini-chip-btn:focus-visible {
  outline: 2px solid #e11d48 !important;
  outline-offset: 1px !important;
}
"@

$replacement = @"
/* Issue A: English Travel Preset Controls (Vacation Tab & Group Expense Splitter) */
html[data-theme="dark"] #tabContentTrip .mini-chip-btn,
html[data-theme="dark"] #tabContentSplit .mini-chip-btn {
  background: #1a233a !important;
  border: 1px solid #334155 !important;
  color: #cbd5e1 !important;
}

html[data-theme="dark"] #tabContentTrip .mini-chip-btn:hover,
html[data-theme="dark"] #tabContentSplit .mini-chip-btn:hover {
  background: #e11d48 !important;
  border-color: #e11d48 !important;
  color: #ffffff !important;
}

html[data-theme="dark"] #tabContentTrip .mini-chip-btn.active,
html[data-theme="dark"] #tabContentSplit .mini-chip-btn.active {
  background: #e11d48 !important;
  border-color: #e11d48 !important;
  color: #ffffff !important;
}

html[data-theme="dark"] #tabContentTrip .mini-chip-btn:focus-visible,
html[data-theme="dark"] #tabContentSplit .mini-chip-btn:focus-visible {
  outline: 2px solid #e11d48 !important;
  outline-offset: 1px !important;
}
"@

# Normalize CRLF / LF for comparison
$normContent = $content.Replace("`r`n", "`n")
$normTarget = $target.Replace("`r`n", "`n")
$normReplacement = $replacement.Replace("`r`n", "`n")

if ($normContent.Contains($normTarget)) {
    # Detect original newline style
    $isCRLF = $content.Contains("`r`n")
    $newContent = $normContent.Replace($normTarget, $normReplacement)
    if ($isCRLF) {
        $newContent = $newContent.Replace("`n", "`r`n")
    }
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($themePath, $newContent, $utf8NoBom)
    Write-Host "SUCCESS: theme.css updated successfully without BOM."
} else {
    Write-Error "Target block not found in theme.css!"
}
