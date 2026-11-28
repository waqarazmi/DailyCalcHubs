$path = "c:\Users\HP\.gemini\antigravity\scratch\DailyCalcHubs_Live\ar\contact\index.html"
$lines = [System.IO.File]::ReadAllLines($path, [System.Text.Encoding]::UTF8)

# Verify start and end line
if ($lines[1557].Trim() -ne "function renderLocalTicketHistory() {" -or $lines[1594].Trim() -ne "}") {
    Write-Error "Line boundary mismatch: line 1557 is '$($lines[1557])', line 1594 is '$($lines[1594])'"
    exit 1
}

$newLines = @(
'    function getLocalizedCategory(cat, lang) {',
'      if (!cat) return "";',
'      if (lang !== "ar") return String(cat);',
'      const trimmed = String(cat).trim();',
'      const map = {',
'        "Calculator Feedback": "\u0645\u0644\u0627\u062D\u0638\u0627\u062A \u062D\u0648\u0644 \u0627\u0644\u062D\u0627\u0633\u0628\u0629",',
'        "Report an Error": "\u0627\u0644\u0625\u0628\u0644\u0627\u0638 \u0639\u0646 \u062E\u0637\u0623",',
'        "Bug Report / Error": "\u0627\u0644\u0625\u0628\u0644\u0627\u0638 \u0639\u0646 \u062E\u0637\u0623",',
'        "General Question": "\u0633\u0624\u0627\u0644 \u0639\u0627\u0645",',
'        "General Inquiry": "\u0627\u0633\u062A\u0641\u0633\u0627\u0631 \u0639\u0627\u0645",',
'        "Website Feedback": "\u0645\u0644\u0627\u062D\u0638\u0627\u062A \u062D\u0648\u0644 \u0627\u0644\u0645\u0648\u0642\u0639",',
'        "Business / Partnership": "\u0634\u0631\u0627\u0643\u0627\u062A \u0648\u0623\u0639\u0645\u0627\u0644",',
'        "Partnership / Business": "\u0634\u0631\u0627\u0643\u0627\u062A \u0648\u0623\u0639\u0645\u0627\u0644",',
'        "Other": "\u0623\u062E\u0631\u0649",',
'        "Saudi Iqama Calculator": "\u062D\u0627\u0633\u0628\u0629 \u0631\u0633\u0648\u0645 \u0627\u0644\u0625\u0642\u0627\u0645\u0629 \u0648\u0627\u0644\u0645\u0631\u0627\u0641\u0642\u064A\u0646",',
'        "Saudi Salary Calculator": "\u062D\u0627\u0633\u0628\u0629 \u0627\u0644\u0631\u0648\u0627\u062A\u0628 \u0648\u0627\u0644\u0628\u062F\u0644\u0627\u062A",',
'        "Saudi Remittance Calculator": "\u062D\u0627\u0633\u0628\u0629 \u062A\u062D\u0648\u064A\u0644 \u0627\u0644\u0623\u0645\u0648\u0627\u0644",',
'        "Shariah SIP Calculator": "\u062D\u0627\u0633\u0628\u0629 \u0627\u0644\u0627\u0633\u062A\u062B\u0645\u0627\u0631 \u0627\u0644\u0634\u0631\u0639\u064A",',
'        "Travel Booking Calculator": "\u062D\u0627\u0633\u0628\u0629 \u062D\u062C\u0648\u0632\u0627\u062A \u0627\u0644\u0633\u0641\u0631",',
'        "Prayer Times": "\u062D\u0627\u0633\u0628\u0629 \u0645\u0648\u0627\u0642\u064A\u062A \u0627\u0644\u0635\u0644\u0627\u0629",',
'        "Everyday Smart Calculator": "\u0627\u0644\u062D\u0627\u0633\u0628\u0629 \u0627\u0644\u064A\u0648\u0645\u064A\u0629 \u0627\u0644\u0630\u0643\u064A\u0629",',
'        "End of Service Gratuity": "\u0645\u0643\u0627\u0641\u0623\u0629 \u0646\u0647\u0627\u064A\u0629 \u0627\u0644\u062E\u062F\u0645\u0629",',
'        "Labor Law & Grievance": "\u0646\u0638\u0627\u0645 \u0627\u0644\u0639\u0645\u0644 \u0648\u0645\u0643\u0627\u0641\u0623\u0629 \u0646\u0647\u0627\u064A\u0629 \u0627\u0644\u062E\u062F\u0645\u0629"',
'      };',
'      return map[trimmed] || trimmed;',
'    }',
'',
'    function formatTicketDate(dateStr, lang) {',
'      if (!dateStr || typeof dateStr !== "string") return "";',
'      if (lang !== "ar") return dateStr;',
'',
'      let cleanStr = dateStr',
'        .replace(/\s*AST\b/i, "")',
'        .replace(/\s*\u0628\u062A\u0648\u0642\u064A\u062A\s*\u0645\u0643\u0629/g, "")',
'        .replace(/[\u200E\u200F]/g, "")',
'        .trim();',
'',
'      let d = null;',
'      if (/\bAST\b/i.test(dateStr)) {',
'        d = new Date(cleanStr + " GMT+0300");',
'        if (isNaN(d.getTime())) d = new Date(cleanStr);',
'      } else {',
'        d = new Date(cleanStr);',
'        if (isNaN(d.getTime())) d = new Date(dateStr);',
'      }',
'',
'      if (!d || isNaN(d.getTime())) {',
'        return dateStr;',
'      }',
'',
'      try {',
'        const formatted = new Intl.DateTimeFormat("ar-SA", {',
'          calendar: "gregory",',
'          year: "numeric",',
'          month: "short",',
'          day: "numeric",',
'          hour: "numeric",',
'          minute: "numeric",',
'          timeZone: "Asia/Riyadh"',
'        }).format(d);',
'',
'        return formatted + " \u0628\u062A\u0648\u0642\u064A\u062A \u0645\u0643\u0629";',
'      } catch (e) {',
'        return dateStr;',
'      }',
'    }',
'',
'    function renderLocalTicketHistory() {',
'      try {',
'        const history = JSON.parse(localStorage.getItem("dch_ticket_history") || "[]");',
'        const panel = document.getElementById("ticketHistoryPanel");',
'        const countSpan = document.getElementById("ticketCount");',
'        const listDiv = document.getElementById("ticketHistoryList");',
'',
'        if (!history || history.length === 0) {',
'          if (panel) panel.style.display = "none";',
'          return;',
'        }',
'',
'        panel.style.display = "block";',
'        countSpan.textContent = history.length;',
'',
'        listDiv.innerHTML = history.map(item => {',
'          const meta = getStatusMeta(item.status, "ar");',
'          const localizedCategory = getLocalizedCategory(item.category, "ar");',
'          const localizedDate = formatTicketDate(item.date, "ar");',
'          return `',
'          <div class="ticket-history-item">',
'            <div>',
'              <strong>${item.id}</strong> \u2014 <span style="color: #64748b;">${localizedCategory}</span>',
'              <div style="font-size: 11.5px; color: #94a3b8;">${localizedDate}</div>',
'            </div>',
'            <span class="ticket-status-badge ${meta.cssClass}">',
'              ${meta.label}',
'            </span>',
'          </div>',
'        `;',
'        }).join("");',
'',
'        const toggleBtn = document.getElementById("ticketHistoryToggle");',
'        toggleBtn.onclick = function() {',
'          const isHidden = listDiv.style.display === "none";',
'          listDiv.style.display = isHidden ? "flex" : "none";',
'          document.getElementById("ticketHistoryChevron").className = isHidden ? "fas fa-chevron-up" : "fas fa-chevron-down";',
'        };',
'      } catch (e) {}',
'    }'
)

$out = [System.Collections.Generic.List[string]]::new()
for ($i = 0; $i -le 1556; $i++) {
    $out.Add($lines[$i])
}
foreach ($nl in $newLines) {
    $out.Add($nl)
}
for ($i = 1595; $i -lt $lines.Length; $i++) {
    $out.Add($lines[$i])
}

$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllLines($path, $out, $utf8NoBom)
Write-Output "Successfully modified $path. Old lines: $($lines.Length), New lines: $($out.Count)"
