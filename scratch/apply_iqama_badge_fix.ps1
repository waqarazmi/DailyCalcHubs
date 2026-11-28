$themePath = "theme.css"
$content = [System.IO.File]::ReadAllText($themePath)

$target = @"
html[data-theme="dark"]:has(head link[rel="canonical"][href="https://dailycalchubs.com/ar/saudi-iqama-calculator/"]) .amount-chip-btn.active,
html[data-theme="dark"] body:has(#iqamaDuration) .amount-chip-btn.active {
  background: #ea580c !important;
  border-color: #ea580c !important;
  color: #ffffff !important;
}
"@

$replacement = @"
html[data-theme="dark"]:has(head link[rel="canonical"][href="https://dailycalchubs.com/ar/saudi-iqama-calculator/"]) .amount-chip-btn.active,
html[data-theme="dark"] body:has(#iqamaDuration) .amount-chip-btn.active {
  background: #ea580c !important;
  border-color: #ea580c !important;
  color: #ffffff !important;
}

/* Arabic Saudi Iqama Calculator - 2026 Standards Badge Night Mode Colors */
html[data-theme="dark"]:has(head link[rel="canonical"][href="https://dailycalchubs.com/ar/saudi-iqama-calculator/"]) .calc-status-badge,
html[data-theme="dark"] body:has(#iqamaDuration) .calc-status-badge {
  background: #292318 !important;
  color: #fbbf24 !important;
  border-color: #80612d !important;
}

html[data-theme="dark"]:has(head link[rel="canonical"][href="https://dailycalchubs.com/ar/saudi-iqama-calculator/"]) .calc-status-badge i,
html[data-theme="dark"] body:has(#iqamaDuration) .calc-status-badge i {
  color: #fbbf24 !important;
}
"@

$normContent = $content.Replace("`r`n", "`n")
$normTarget = $target.Replace("`r`n", "`n")
$normReplacement = $replacement.Replace("`r`n", "`n")

if ($normContent.Contains($normTarget)) {
    $isCRLF = $content.Contains("`r`n")
    $newContent = $normContent.Replace($normTarget, $normReplacement)
    if ($isCRLF) {
        $newContent = $newContent.Replace("`n", "`r`n")
    }
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($themePath, $newContent, $utf8NoBom)
    Write-Host "SUCCESS: theme.css updated successfully with Iqama 2026 badge night mode colors."
} else {
    Write-Error "Target block not found in theme.css!"
}
