$path = "theme.css"
$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
$lines = [System.Collections.Generic.List[string]]([System.IO.File]::ReadAllLines($path, $utf8NoBom))

# Remove BOM from first line if present
if ($lines.Count -gt 0 -and $lines[0].StartsWith([char]0xFEFF)) {
    $lines[0] = $lines[0].Substring(1)
}

# 1. Update lines around 4567 for Travel Result Card styles
$found1 = $false
for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match '^\s*html\[data-theme="dark"\]\s+\.salary-result-card\.highlight\s+\.salary-result-val\s*\{') {
        $j = $i
        while ($j -lt $lines.Count -and $lines[$j] -notmatch '^\s*\}') { $j++ }
        if ($j -lt $lines.Count) {
            [string[]]$insertRules = @(
                'html[data-theme="dark"] .travel-result-label,',
                'html[data-theme="dark"] .travel-result-sub {',
                '  color: #94a3b8 !important;',
                '}',
                'html[data-theme="dark"] .travel-result-card.highlight .travel-result-val {',
                '  color: #fda4af !important;',
                '}',
                'html[data-theme="dark"] .travel-result-card.highlight .travel-result-label {',
                '  color: #fecdd3 !important;',
                '}'
            )
            $lines.InsertRange($j + 1, [System.Collections.Generic.IEnumerable[string]]$insertRules)
            $found1 = $true
            Write-Output "Inserted travel result highlight and label dark styles at line $($j + 1)"
            break
        }
    }
}

# 2. Update lines around ticket-history-item for ticket status badges
$found2 = $false
for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match '^\s*html\[data-theme="dark"\]\s+\.ticket-history-item\s*\{') {
        [string[]]$baseRules = @(
            '/* Ticket History Status Badges (Light Base) */',
            '.ticket-status-badge {',
            '  font-size: 11px;',
            '  font-weight: 700;',
            '  padding: 2px 8px;',
            '  border-radius: 10px;',
            '  display: inline-block;',
            '  line-height: 1.4;',
            '  border: 1px solid transparent;',
            '}',
            '.ticket-status-badge.ticket-status-auto {',
            '  background: #ecfdf5;',
            '  color: #065f46;',
            '  border-color: #a7f3d0;',
            '}',
            '.ticket-status-badge.ticket-status-review {',
            '  background: #fef3c7;',
            '  color: #92400e;',
            '  border-color: #fde68a;',
            '}',
            '.ticket-status-badge.ticket-status-neutral {',
            '  background: #f1f5f9;',
            '  color: #475569;',
            '  border-color: #cbd5e1;',
            '}'
        )
        $lines.InsertRange($i, [System.Collections.Generic.IEnumerable[string]]$baseRules)

        $k = $i + $baseRules.Length
        while ($k -lt $lines.Count -and $lines[$k] -notmatch '^\s*\}') { $k++ }
        if ($k -lt $lines.Count) {
            [string[]]$darkRules = @(
                'html[data-theme="dark"] .ticket-status-badge.ticket-status-auto {',
                '  background: rgba(6, 95, 70, 0.3) !important;',
                '  color: #6ee7b7 !important;',
                '  border-color: rgba(110, 231, 183, 0.35) !important;',
                '}',
                'html[data-theme="dark"] .ticket-status-badge.ticket-status-review {',
                '  background: rgba(146, 64, 14, 0.3) !important;',
                '  color: #fcd34d !important;',
                '  border-color: rgba(252, 211, 77, 0.35) !important;',
                '}',
                'html[data-theme="dark"] .ticket-status-badge.ticket-status-neutral {',
                '  background: rgba(148, 163, 184, 0.2) !important;',
                '  color: #cbd5e1 !important;',
                '  border-color: rgba(203, 213, 225, 0.25) !important;',
                '}'
            )
            $lines.InsertRange($k + 1, [System.Collections.Generic.IEnumerable[string]]$darkRules)
            $found2 = $true
            Write-Output "Inserted ticket badge dark styles at line $($k + 1)"
            break
        }
    }
}

if ($found1 -and $found2) {
    [System.IO.File]::WriteAllLines($path, $lines, $utf8NoBom)
    Write-Output "SUCCESS: theme.css updated cleanly without BOM."
} else {
    Write-Error "Failed: found1=$found1, found2=$found2"
}
