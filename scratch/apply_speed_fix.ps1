$path = "theme.css"
$content = [System.IO.File]::ReadAllText($path)

$target = @"
html[data-theme="dark"] .provider-table td,
html[data-theme="dark"] .comparison-table td {
  border-bottom-color: #1e293b !important;
  color: #f8fafc !important;
}
"@

$replacement = @"
html[data-theme="dark"] .provider-table td,
html[data-theme="dark"] .comparison-table td {
  border-bottom-color: #1e293b !important;
  color: #f8fafc !important;
}
/* Remittance Dynamic Comparison Table - Speed Column Night Mode Contrast */
html[data-theme="dark"] .provider-cell-speed span {
  color: #94a3b8 !important;
}
html[data-theme="dark"] .provider-cell-speed span[style*="#16a34a"],
html[data-theme="dark"] .provider-cell-speed span:has(i) {
  color: #16a34a !important;
}
html[data-theme="dark"] .provider-cell-speed span i {
  color: #16a34a !important;
}
"@

# Normalize line endings for replacement match
$crlfTarget = $target.Replace("`r`n", "`n").Replace("`n", "`r`n")
$crlfReplacement = $replacement.Replace("`r`n", "`n").Replace("`n", "`r`n")

if ($content.Contains($crlfTarget)) {
    $newContent = $content.Replace($crlfTarget, $crlfReplacement)
    [System.IO.File]::WriteAllText($path, $newContent)
    Write-Output "Successfully updated theme.css with Speed column dark mode rules."
} else {
    Write-Error "Target string not found in theme.css!"
}
