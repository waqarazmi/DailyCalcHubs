$utf8NoBom = [System.Text.UTF8Encoding]::new($false)

function Update-ContactPage($filePath, $lang) {
    $lines = [System.Collections.Generic.List[string]]([System.IO.File]::ReadAllLines($filePath, $utf8NoBom))
    
    # 1. Update confirmation wording
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lang -eq 'en' -and $lines[$i] -match 'An automatic confirmation has been sent to your email') {
            $lines[$i] = '          <p style="margin-bottom: 8px;">Thank you for contacting DailyCalcHubs. An automatic confirmation has been dispatched immediately to your email (<strong>${sanitizeInput(email)}</strong>). Actual delivery time to your inbox may vary depending on your email provider.</p>'
            Write-Output "Updated EN confirmation wording at line $i"
        }
        if ($lang -eq 'ar' -and $lines[$i] -match 'تم إرسال تأكيد تلقائي إلى بريدك الإلكتروني') {
            $lines[$i] = '          <p style="margin-bottom: 8px;">\u0634\u0643\u0631\u0627\u064B \u0644\u062A\u0648\u0627\u0635\u0644\u0643 \u0645\u0639\u0646\u0627. \u062A\u0645 \u0625\u0631\u0633\u0627\u0644 \u062A\u0623\u0643\u064A\u062F \u062A\u0644\u0642\u0627\u0626\u064A \u0641\u0648\u0631\u0627\u064B \u0625\u0644\u0649 \u0628\u0631\u064A\u062F\u0643 \u0627\u0644\u0625\u0644\u0643\u062A\u0631\u0648\u0646\u064A (<strong>${sanitizeInput(email)}</strong>)\u060C \u0648\u0642\u062F \u064A\u062E\u062A\u0644\u0641 \u0648\u0642\u062A \u0648\u0635\u0648\u0644\u0647 \u0625\u0644\u0649 \u0635\u0646\u062F\u0648\u0642 \u0627\u0644\u0648\u0627\u0631\u062F \u0628\u062D\u0633\u0628 \u0645\u0632\u0648\u062F \u0627\u0644\u0628\u0631\u064A\u062F \u0644\u062F\u064A\u0643.</p>'
            Write-Output "Updated AR confirmation wording at line $i"
        }
    }

    # 2. Add response validation after fetch('/api/contact')
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match 'fetch\(''/api/contact''' -or $lines[$i] -match 'fetch\("/api/contact"') {
            # Find closing of fetch call
            $j = $i
            while ($j -lt $lines.Count -and $lines[$j] -notmatch '^\s*\}\);\s*$') { $j++ }
            if ($j -lt $lines.Count) {
                # In AR, make sure it is assigned to const response
                if ($lines[$i] -notmatch 'const response\s*=') {
                    $lines[$i] = $lines[$i].Replace('await fetch(', 'const response = await fetch(')
                }
                [string[]]$checkRules = @(
                    '',
                    '        const resData = await response.json();',
                    '        if (!response.ok || !resData.success) {',
                    '          throw new Error(resData.error || ''Server error processing contact request'');',
                    '        }'
                )
                $lines.InsertRange($j + 1, [System.Collections.Generic.IEnumerable[string]]$checkRules)
                Write-Output "Inserted response validation after fetch at line $($j + 1) in $filePath"
                break
            }
        }
    }

    # 3. Canonical status in saveLocalTicket on Arabic page
    if ($lang -eq 'ar') {
        for ($i = 0; $i -lt $lines.Count; $i++) {
            if ($lines[$i] -match 'status:\s*triage\.isSafe\s*\?') {
                $lines[$i] = '          status: triage.isSafe ? ''Auto-Responded'' : ''Needs Review'','
                Write-Output "Standardized saveLocalTicket status to canonical English in AR at line $i"
                break
            }
        }
    }

    # 4. Insert getStatusMeta helper before renderLocalTicketHistory
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match 'function renderLocalTicketHistory\(\)') {
            [string[]]$helperLines = @(
                '    function getStatusMeta(status, lang) {',
                '      const s = String(status || '''').trim();',
                '      if (s === ''Needs Review'' || s === ''\u062A\u062D\u062A\u0627\u062C \u0625\u0644\u0649 \u0645\u0631\u0627\u062C\u0639\u0629'' || s.includes(''\u0645\u0631\u0627\u062C\u0639\u0629'') || s.includes(''\u0627\u0644\u0645\u0631\u0627\u062C\u0639\u0629'')) {',
                '        return {',
                '          cssClass: ''ticket-status-review'',',
                '          label: lang === ''ar'' ? ''\u062A\u062D\u062A\u0627\u062C \u0625\u0644\u0649 \u0645\u0631\u0627\u062C\u0639\u0629'' : ''Needs Review''',
                '        };',
                '      }',
                '      if (s === ''Auto-Responded'' || s === ''\u062A\u0645 \u0627\u0644\u0631\u062F \u062A\u0644\u0642\u0627\u0626\u064A\u0627\u064B'' || s.includes(''\u062A\u0644\u0642\u0627\u0626\u064A'') || s.includes(''\u0627\u0644\u0622\u0644\u064A'') || s.includes(''\u0645\u064F\u062C\u0627\u0628'')) {',
                '        return {',
                '          cssClass: ''ticket-status-auto'',',
                '          label: lang === ''ar'' ? ''\u062A\u0645 \u0627\u0644\u0631\u062F \u062A\u0644\u0642\u0627\u0626\u064A\u0627\u064B'' : ''Auto-Responded''',
                '        };',
                '      }',
                '      return {',
                '        cssClass: ''ticket-status-neutral'',',
                '        label: lang === ''ar'' ? (s === ''Received'' ? ''\u062A\u0645 \u0627\u0644\u0627\u0633\u062A\u0644\u0627\u0645'' : (s || ''\u062A\u0645 \u0627\u0644\u0627\u0633\u062A\u0644\u0627\u0645'')) : (s === ''\u062A\u0645 \u0627\u0644\u0627\u0633\u062A\u0644\u0627\u0645'' ? ''Received'' : (s || ''Received''))',
                '      };',
                '    }',
                ''
            )
            $lines.InsertRange($i, [System.Collections.Generic.IEnumerable[string]]$helperLines)
            Write-Output "Inserted getStatusMeta helper at line $i in $filePath"
            break
        }
    }

    # 5. Update renderLocalTicketHistory map function
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match 'listDiv\.innerHTML\s*=\s*history\.map') {
            # Find end of map block: .join('');
            $j = $i
            while ($j -lt $lines.Count -and $lines[$j] -notmatch '\)\.join\(''''\);') { $j++ }
            if ($j -lt $lines.Count) {
                # Remove lines from $i to $j
                $countToRemove = ($j - $i) + 1
                $lines.RemoveRange($i, $countToRemove)
                
                [string[]]$newMapLines = @(
                    "        listDiv.innerHTML = history.map(item => {",
                    "          const meta = getStatusMeta(item.status, '$lang');",
                    "          return `",
                    "          <div class=""ticket-history-item"">",
                    "            <div>",
                    "              <strong>`${item.id}</strong> — <span style=""color: #64748b;"">`${item.category}</span>",
                    "              <div style=""font-size: 11.5px; color: #94a3b8;"">`${item.date}</div>",
                    "            </div>",
                    "            <span class=""ticket-status-badge `${meta.cssClass}"">",
                    "              `${meta.label}",
                    "            </span>",
                    "          </div>",
                    "        `;",
                    "        }).join('');"
                )
                $lines.InsertRange($i, [System.Collections.Generic.IEnumerable[string]]$newMapLines)
                Write-Output "Replaced ticket history map rendering at line $i in $filePath"
                break
            }
        }
    }

    [System.IO.File]::WriteAllLines($filePath, $lines, $utf8NoBom)
    Write-Output "Successfully saved $filePath"
}

Update-ContactPage "contact/index.html" "en"
Update-ContactPage "ar/contact/index.html" "ar"
