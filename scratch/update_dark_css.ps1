$filePath = "saudi-remittance-calculator\remittance-fee\index.html"
$content = [System.IO.File]::ReadAllText($filePath, [System.Text.Encoding]::UTF8)

$oldBlock = @"
    /* Night Mode overrides for Custom Dropdown */
    html[data-theme="dark"] .custom-fee-trigger {
      color: #f8fafc;
    }
    html[data-theme="dark"] .custom-fee-trigger-arrow {
      color: #94a3b8;
    }
    html[data-theme="dark"] .custom-fee-menu {
      background: #1a233a;
      border: 1.5px solid #334155;
      box-shadow: 0 10px 25px -5px rgba(0, 0, 0, 0.55), 0 8px 10px -6px rgba(0, 0, 0, 0.4);
    }
    html[data-theme="dark"] .custom-fee-option {
      color: #e2e8f0;
    }
    html[data-theme="dark"] .custom-fee-option:hover,
    html[data-theme="dark"] .custom-fee-option.active-focused {
      background: #24304f;
      color: #ffffff;
    }
    html[data-theme="dark"] .custom-fee-option.selected {
      background: rgba(56, 189, 248, 0.16);
      color: #38bdf8;
    }
    html[data-theme="dark"] .custom-fee-option.selected.active-focused {
      background: rgba(56, 189, 248, 0.28);
    }
    html[data-theme="dark"] .custom-fee-check {
      color: #38bdf8;
    }
"@

$newBlock = @"
    /* Night Mode overrides for Custom Dropdown */
    html[data-theme="dark"] .custom-fee-trigger {
      color: #f8fafc !important;
    }
    html[data-theme="dark"] .custom-fee-trigger-arrow {
      color: #94a3b8 !important;
    }
    html[data-theme="dark"] .custom-fee-menu {
      background: #1a233a !important;
      border: 1.5px solid #334155 !important;
      box-shadow: 0 10px 25px -5px rgba(0, 0, 0, 0.55), 0 8px 10px -6px rgba(0, 0, 0, 0.4) !important;
    }
    html[data-theme="dark"] .custom-fee-option {
      color: #e2e8f0 !important;
    }
    html[data-theme="dark"] .custom-fee-option:hover,
    html[data-theme="dark"] .custom-fee-option.active-focused {
      background: #24304f !important;
      color: #ffffff !important;
    }
    html[data-theme="dark"] .custom-fee-option.selected {
      background: rgba(56, 189, 248, 0.16) !important;
      color: #38bdf8 !important;
    }
    html[data-theme="dark"] .custom-fee-option.selected.active-focused {
      background: rgba(56, 189, 248, 0.28) !important;
      color: #38bdf8 !important;
    }
    html[data-theme="dark"] .custom-fee-check {
      color: #38bdf8 !important;
    }
"@

$regex = '(?s)/\* Night Mode overrides for Custom Dropdown \*/.+?html\[data-theme="dark"\] \.custom-fee-check \{\s*color: #38bdf8;\s*\}'
if ($content -match $regex) {
    $content = [System.Text.RegularExpressions.Regex]::Replace($content, $regex, $newBlock.Trim())
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($filePath, $content, $utf8NoBom)
    Write-Output "Applied !important to Night Mode custom dropdown CSS."
} else {
    Write-Error "Could not find Night Mode block regex!"
}
