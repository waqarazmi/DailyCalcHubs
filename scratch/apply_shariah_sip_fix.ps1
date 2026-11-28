$themePath = "theme.css"
$content = [System.IO.File]::ReadAllText($themePath)

# Target 1: Pure ASCII match for English chips
$target1 = @"
html[data-theme="dark"] #tabContentSip .mini-chip-btn {
  background: #1a233a !important;
  border: 1px solid #334155 !important;
  color: #cbd5e1 !important;
}

html[data-theme="dark"] #tabContentSip .mini-chip-btn:hover,
html[data-theme="dark"] #tabContentSip .mini-chip-btn.active {
  background: #b45309 !important;
  border-color: #b45309 !important;
  color: #ffffff !important;
}

html[data-theme="dark"] #tabContentSip .mini-chip-btn:focus-visible {
  outline: 2px solid #b45309 !important;
  outline-offset: 1px !important;
}
"@

$replacement1 = @"
html[data-theme="dark"] #tabContentSip .mini-chip-btn,
html[data-theme="dark"] #tabContentGoal .mini-chip-btn {
  background: #1a233a !important;
  border: 1px solid #334155 !important;
  color: #cbd5e1 !important;
}

html[data-theme="dark"] #tabContentSip .mini-chip-btn:hover,
html[data-theme="dark"] #tabContentSip .mini-chip-btn.active,
html[data-theme="dark"] #tabContentGoal .mini-chip-btn:hover,
html[data-theme="dark"] #tabContentGoal .mini-chip-btn.active {
  background: #b45309 !important;
  border-color: #b45309 !important;
  color: #ffffff !important;
}

html[data-theme="dark"] #tabContentSip .mini-chip-btn:focus-visible,
html[data-theme="dark"] #tabContentGoal .mini-chip-btn:focus-visible {
  outline: 2px solid #b45309 !important;
  outline-offset: 1px !important;
}
"@

# Target 2: Pure ASCII match for Arabic Showcase Header
$target2 = @"
html[data-theme="dark"]:has(head link[rel="canonical"][href="https://dailycalchubs.com/ar/shariah-sip-calculator/"]) .showcase-header,
html[data-theme="dark"] body:has(#hubSipMonthly) .showcase-header {
  border-bottom-color: #1e293b !important;
}
"@

$replacement2 = @"
html[data-theme="dark"]:has(head link[rel="canonical"][href="https://dailycalchubs.com/ar/shariah-sip-calculator/"]) .showcase-header,
html[data-theme="dark"] body:has(#hubSipMonthly) .showcase-header {
  border-bottom-color: #1e293b !important;
}

/* Target 4: Arabic Shariah SIP Calculator -- Non-Highlighted Goal Result Cards */
html[data-theme="dark"]:has(head link[rel="canonical"][href="https://dailycalchubs.com/ar/shariah-sip-calculator/"]) #resultsGoalWrap .sip-result-card:not(.highlight),
html[data-theme="dark"] body:has(#hubSipMonthly) #resultsGoalWrap .sip-result-card:not(.highlight) {
  background: #1a233a !important;
  border: 1px solid #1e293b !important;
  color: #cbd5e1 !important;
}

html[data-theme="dark"]:has(head link[rel="canonical"][href="https://dailycalchubs.com/ar/shariah-sip-calculator/"]) #resultsGoalWrap .sip-result-card:not(.highlight) .sip-result-label,
html[data-theme="dark"] body:has(#hubSipMonthly) #resultsGoalWrap .sip-result-card:not(.highlight) .sip-result-label {
  color: #94a3b8 !important;
}

html[data-theme="dark"]:has(head link[rel="canonical"][href="https://dailycalchubs.com/ar/shariah-sip-calculator/"]) #resultsGoalWrap .sip-result-card:not(.highlight) .sip-result-val,
html[data-theme="dark"] body:has(#hubSipMonthly) #resultsGoalWrap .sip-result-card:not(.highlight) .sip-result-val {
  color: #f8fafc !important;
}

html[data-theme="dark"]:has(head link[rel="canonical"][href="https://dailycalchubs.com/ar/shariah-sip-calculator/"]) #resultsGoalWrap #resHubGoalGain,
html[data-theme="dark"] body:has(#hubSipMonthly) #resultsGoalWrap #resHubGoalGain {
  color: #4ade80 !important;
}

html[data-theme="dark"]:has(head link[rel="canonical"][href="https://dailycalchubs.com/ar/shariah-sip-calculator/"]) #resultsGoalWrap .sip-result-card:not(.highlight) .sip-result-sub,
html[data-theme="dark"] body:has(#hubSipMonthly) #resultsGoalWrap .sip-result-card:not(.highlight) .sip-result-sub {
  color: #94a3b8 !important;
}
"@

# Normalize CRLF / LF for comparison
$normContent = $content.Replace("`r`n", "`n")
$normTarget1 = $target1.Replace("`r`n", "`n")
$normReplacement1 = $replacement1.Replace("`r`n", "`n")
$normTarget2 = $target2.Replace("`r`n", "`n")
$normReplacement2 = $replacement2.Replace("`r`n", "`n")

if (-not $normContent.Contains($normTarget1)) {
    Write-Error "Target block 1 (English chips) not found in theme.css!"
    exit 1
}

if (-not $normContent.Contains($normTarget2)) {
    Write-Error "Target block 2 (Arabic result cards) not found in theme.css!"
    exit 1
}

$isCRLF = $content.Contains("`r`n")
$newContent = $normContent.Replace($normTarget1, $normReplacement1).Replace($normTarget2, $normReplacement2)

if ($isCRLF) {
    $newContent = $newContent.Replace("`n", "`r`n")
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($themePath, $newContent, $utf8NoBom)
Write-Output "SUCCESS: theme.css updated successfully with Path A fixes (UTF-8 without BOM)."
