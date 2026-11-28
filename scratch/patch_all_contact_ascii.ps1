$csharpCode = @'
using System;
using System.IO;
using System.Text;

public class ContactPatcher {
    public static void PatchAll() {
        PatchEn();
        PatchAr();
    }

    private static string ReplaceBetween(string src, string startMarker, string endMarker, string replacement) {
        int idx1 = src.IndexOf(startMarker);
        if (idx1 == -1) throw new Exception("Start marker not found: " + startMarker);
        int idx2 = src.IndexOf(endMarker, idx1 + startMarker.Length);
        if (idx2 == -1) throw new Exception("End marker not found: " + endMarker);
        return src.Substring(0, idx1) + replacement + src.Substring(idx2 + endMarker.Length);
    }

    private static void PatchEn() {
        string path = "contact/index.html";
        string text = File.ReadAllText(path, Encoding.UTF8);

        // 1. Replace formsubmit payload with clean fetch & response check
        string start1 = "statusBox.style.display = 'none';";
        string end1 = "// Record submission timestamp for anti-spam";
        string repl1 = "statusBox.style.display = 'none';\r\n\r\n      try {\r\n        // Dispatch to DailyCalcHubs Cloudflare Serverless Helpdesk API\r\n        const response = await fetch('/api/contact', {\r\n          method: 'POST',\r\n          headers: {\r\n            'Content-Type': 'application/json',\r\n            'Accept': 'application/json'\r\n          },\r\n          body: JSON.stringify({\r\n            name: sanitizeInput(name),\r\n            email: sanitizeInput(email),\r\n            ticket_id: ticketId,\r\n            submission_time: timestampAST,\r\n            category: sanitizeInput(category),\r\n            subject: sanitizeInput(subject),\r\n            message: message,\r\n            triage_topic: triage.isSafe && triage.groundedAnswer ? triage.topic : null,\r\n            grounded_answer: triage.isSafe && triage.groundedAnswer ? triage.groundedAnswer : null,\r\n            guide_url: triage.isSafe && triage.guideUrl ? triage.guideUrl : null,\r\n            guide_name: triage.isSafe && triage.guideName ? triage.guideName : null,\r\n            lang: 'en'\r\n          })\r\n        });\r\n\r\n        const resData = await response.json();\r\n        if (!response.ok || !resData.success) {\r\n          throw new Error(resData.error || 'Server error processing contact request');\r\n        }\r\n\r\n        // Record submission timestamp for anti-spam";

        text = ReplaceBetween(text, start1, end1, repl1);

        // 2. Update confirmation wording
        string start2 = "<p style=\"margin-bottom: 8px;\">";
        int idxSuccess = text.IndexOf("statusBox.className = 'form-status success';");
        int idxP = text.IndexOf(start2, idxSuccess);
        int idxPEnd = text.IndexOf("</p>", idxP);
        string repl2 = "<p style=\"margin-bottom: 8px;\">Thank you for contacting DailyCalcHubs. An automatic confirmation has been dispatched immediately to your email (<strong>${sanitizeInput(email)}</strong>). Actual delivery time to your inbox may vary depending on your email provider.</p>";
        text = text.Substring(0, idxP) + repl2 + text.Substring(idxPEnd + 4);

        // 3. Add getStatusMeta before renderLocalTicketHistory
        string helperDef = "    function getStatusMeta(status, lang) {\r\n" +
            "      const s = String(status || '').trim();\r\n" +
            "      if (s === 'Needs Review' || s === '\\u062A\\u062D\\u062A\\u0627\\u062C \\u0625\\u0644\\u0649 \\u0645\\u0631\\u0627\\u062C\\u0639\\u0629' || s.includes('\\u0645\\u0631\\u0627\\u062C\\u0639\\u0629') || s.includes('\\u0627\\u0644\\u0645\\u0631\\u0627\\u062C\\u0639\\u0629')) {\r\n" +
            "        return {\r\n" +
            "          cssClass: 'ticket-status-review',\r\n" +
            "          label: lang === 'ar' ? '\\u062A\\u062D\\u062A\\u0627\\u062C \\u0625\\u0644\\u0649 \\u0645\\u0631\\u0627\\u062C\\u0639\\u0629' : 'Needs Review'\r\n" +
            "        };\r\n" +
            "      }\r\n" +
            "      if (s === 'Auto-Responded' || s === '\\u062A\\u0645 \\u0627\\u0644\\u0631\\u062F \\u062A\\u0644\\u0642\\u0627\\u0626\\u064A\\u0627\\u064B' || s.includes('\\u062A\\u0644\\u0642\\u0627\\u0626\\u064A') || s.includes('\\u0627\\u0644\\u0622\\u0644\\u064A') || s.includes('\\u0645\\u064F\\u062C\\u0627\\u0628')) {\r\n" +
            "        return {\r\n" +
            "          cssClass: 'ticket-status-auto',\r\n" +
            "          label: lang === 'ar' ? '\\u062A\\u0645 \\u0627\\u0644\\u0631\\u062F \\u062A\\u0644\\u0642\\u0627\\u0626\\u064A\\u0627\\u064B' : 'Auto-Responded'\r\n" +
            "        };\r\n" +
            "      }\r\n" +
            "      return {\r\n" +
            "        cssClass: 'ticket-status-neutral',\r\n" +
            "        label: lang === 'ar' ? (s === 'Received' ? '\\u062A\\u0645 \\u0627\\u0644\\u0627\\u0633\\u062A\\u0644\\u0627\\u0645' : (s || '\\u062A\\u0645 \\u0627\\u0644\\u0627\\u0633\\u062A\\u0644\\u0627\\u0645')) : (s === '\\u062A\\u0645 \\u0627\\u0644\\u0627\\u0633\\u062A\\u0644\\u0627\\u0645' ? 'Received' : (s || 'Received'))\r\n" +
            "      };\r\n" +
            "    }\r\n\r\n    function renderLocalTicketHistory() {";

        if (!text.Contains("function getStatusMeta(")) {
            text = text.Replace("function renderLocalTicketHistory() {", helperDef);
        }

        // 4. Update badge map rendering
        string startMap = "listDiv.innerHTML = history.map(item => `";
        string endMap = "`).join('');";
        string replMap = "listDiv.innerHTML = history.map(item => {\r\n" +
            "          const meta = getStatusMeta(item.status, 'en');\r\n" +
            "          return `\r\n" +
            "          <div class=\"ticket-history-item\">\r\n" +
            "            <div>\r\n" +
            "              <strong>${item.id}</strong> \\u2014 <span style=\"color: #64748b;\">${item.category}</span>\r\n" +
            "              <div style=\"font-size: 11.5px; color: #94a3b8;\">${item.date}</div>\r\n" +
            "            </div>\r\n" +
            "            <span class=\"ticket-status-badge ${meta.cssClass}\">\r\n" +
            "              ${meta.label}\r\n" +
            "            </span>\r\n" +
            "          </div>\r\n" +
            "        `;\r\n" +
            "        }).join('');";
        text = ReplaceBetween(text, startMap, endMap, replMap);

        File.WriteAllText(path, text, new UTF8Encoding(false));
        Console.WriteLine("SUCCESS: Patched contact/index.html");
    }

    private static void PatchAr() {
        string path = "ar/contact/index.html";
        string text = File.ReadAllText(path, Encoding.UTF8);

        // 1. Replace formsubmit payload with clean fetch & response check
        string start1 = "statusBox.style.display = 'none';";
        string end1 = "localStorage.setItem('dch_last_contact_time', String(nowMs));";
        string repl1 = "statusBox.style.display = 'none';\r\n\r\n      try {\r\n        // Dispatch to DailyCalcHubs Cloudflare Serverless Helpdesk API\r\n        const response = await fetch('/api/contact', {\r\n          method: 'POST',\r\n          headers: {\r\n            'Content-Type': 'application/json',\r\n            'Accept': 'application/json'\r\n          },\r\n          body: JSON.stringify({\r\n            name: sanitizeInput(name),\r\n            email: sanitizeInput(email),\r\n            ticket_id: ticketId,\r\n            submission_time: timestampAST,\r\n            category: sanitizeInput(category),\r\n            subject: sanitizeInput(subject),\r\n            message: message,\r\n            triage_topic: triage.isSafe && triage.groundedAnswer ? triage.topic : null,\r\n            grounded_answer: triage.isSafe && triage.groundedAnswer ? triage.groundedAnswer : null,\r\n            guide_url: triage.isSafe && triage.guideUrl ? triage.guideUrl : null,\r\n            guide_name: triage.isSafe && triage.guideName ? triage.guideName : null,\r\n            lang: 'ar'\r\n          })\r\n        });\r\n\r\n        const resData = await response.json();\r\n        if (!response.ok || !resData.success) {\r\n          throw new Error(resData.error || 'Server error processing contact request');\r\n        }\r\n\r\n        localStorage.setItem('dch_last_contact_time', String(nowMs));";

        text = ReplaceBetween(text, start1, end1, repl1);

        // 2. Canonical status in saveLocalTicket
        string startStatus = "status: triage.isSafe ?";
        string endStatus = "isSafe: triage.isSafe";
        string replStatus = "status: triage.isSafe ? 'Auto-Responded' : 'Needs Review',\r\n          isSafe: triage.isSafe";
        text = ReplaceBetween(text, startStatus, endStatus, replStatus);

        // 3. Update confirmation wording
        string start2 = "<p style=\"margin-bottom: 8px;\">";
        int idxSuccess = text.IndexOf("statusBox.className = 'form-status success';");
        int idxP = text.IndexOf(start2, idxSuccess);
        int idxPEnd = text.IndexOf("</p>", idxP);
        string repl2 = "<p style=\"margin-bottom: 8px;\">\\u0634\\u0643\\u0631\\u0627\\u064B \\u0644\\u062A\\u0648\\u0627\\u0635\\u0644\\u0643 \\u0645\\u0639\\u0646\\u0627. \\u062A\\u0645 \\u0625\\u0631\\u0633\\u0627\\u0644 \\u062A\\u0623\\u0643\\u064A\\u062F \\u062A\\u0644\\u0642\\u0627\\u0626\\u064A \\u0641\\u0648\\u0631\\u0627\\u064B \\u0625\\u0644\\u0649 \\u0628\\u0631\\u064A\\u062F\\u0643 \\u0627\\u0644\\u0625\\u0644\\u0643\\u062A\\u0631\\u0648\\u0646\\u064A (<strong>${sanitizeInput(email)}</strong>)\\u060C \\u0648\\u0642\\u062F \\u064A\\u062E\\u062A\\u0644\\u0641 \\u0648\\u0642\\u062A \\u0648\\u0635\\u0648\\u0644\\u0647 \\u0625\\u0644\\u0649 \\u0635\\u0646\\u062F\\u0648\\u0642 \\u0627\\u0644\\u0648\\u0627\\u0631\\u062F \\u0628\\u062D\\u0633\\u0628 \\u0645\\u0632\\u0648\\u062F \\u0627\\u0644\\u0628\\u0631\\u064A\\u062F \\u0644\\u062F\\u064A\\u0643.</p>";
        text = text.Substring(0, idxP) + repl2 + text.Substring(idxPEnd + 4);

        // 4. Add getStatusMeta before renderLocalTicketHistory
        string helperDef = "    function getStatusMeta(status, lang) {\r\n" +
            "      const s = String(status || '').trim();\r\n" +
            "      if (s === 'Needs Review' || s === '\\u062A\\u062D\\u062A\\u0627\\u062C \\u0625\\u0644\\u0649 \\u0645\\u0631\\u0627\\u062C\\u0639\\u0629' || s.includes('\\u0645\\u0631\\u0627\\u062C\\u0639\\u0629') || s.includes('\\u0627\\u0644\\u0645\\u0631\\u0627\\u062C\\u0639\\u0629')) {\r\n" +
            "        return {\r\n" +
            "          cssClass: 'ticket-status-review',\r\n" +
            "          label: lang === 'ar' ? '\\u062A\\u062D\\u062A\\u0627\\u062C \\u0625\\u0644\\u0649 \\u0645\\u0631\\u0627\\u062C\\u0639\\u0629' : 'Needs Review'\r\n" +
            "        };\r\n" +
            "      }\r\n" +
            "      if (s === 'Auto-Responded' || s === '\\u062A\\u0645 \\u0627\\u0644\\u0631\\u062F \\u062A\\u0644\\u0642\\u0627\\u0626\\u064A\\u0627\\u064B' || s.includes('\\u062A\\u0644\\u0642\\u0627\\u0626\\u064A') || s.includes('\\u0627\\u0644\\u0622\\u0644\\u064A') || s.includes('\\u0645\\u064F\\u062C\\u0627\\u0628')) {\r\n" +
            "        return {\r\n" +
            "          cssClass: 'ticket-status-auto',\r\n" +
            "          label: lang === 'ar' ? '\\u062A\\u0645 \\u0627\\u0644\\u0631\\u062F \\u062A\\u0644\\u0642\\u0627\\u0626\\u064A\\u0627\\u064B' : 'Auto-Responded'\r\n" +
            "        };\r\n" +
            "      }\r\n" +
            "      return {\r\n" +
            "        cssClass: 'ticket-status-neutral',\r\n" +
            "        label: lang === 'ar' ? (s === 'Received' ? '\\u062A\\u0645 \\u0627\\u0644\\u0627\\u0633\\u062A\\u0644\\u0627\\u0645' : (s || '\\u062A\\u0645 \\u0627\\u0644\\u0627\\u0633\\u062A\\u0644\\u0627\\u0645')) : (s === '\\u062A\\u0645 \\u0627\\u0644\\u0627\\u0633\\u062A\\u0644\\u0627\\u0645' ? 'Received' : (s || 'Received'))\r\n" +
            "      };\r\n" +
            "    }\r\n\r\n    function renderLocalTicketHistory() {";

        if (!text.Contains("function getStatusMeta(")) {
            text = text.Replace("function renderLocalTicketHistory() {", helperDef);
        }

        // 5. Update badge map rendering
        string startMap = "listDiv.innerHTML = history.map(item => `";
        string endMap = "`).join('');";
        string replMap = "listDiv.innerHTML = history.map(item => {\r\n" +
            "          const meta = getStatusMeta(item.status, 'ar');\r\n" +
            "          return `\r\n" +
            "          <div class=\"ticket-history-item\">\r\n" +
            "            <div>\r\n" +
            "              <strong>${item.id}</strong> \\u2014 <span style=\"color: #64748b;\">${item.category}</span>\r\n" +
            "              <div style=\"font-size: 11.5px; color: #94a3b8;\">${item.date}</div>\r\n" +
            "            </div>\r\n" +
            "            <span class=\"ticket-status-badge ${meta.cssClass}\">\r\n" +
            "              ${meta.label}\r\n" +
            "            </span>\r\n" +
            "          </div>\r\n" +
            "        `;\r\n" +
            "        }).join('');";
        text = ReplaceBetween(text, startMap, endMap, replMap);

        File.WriteAllText(path, text, new UTF8Encoding(false));
        Console.WriteLine("SUCCESS: Patched ar/contact/index.html");
    }
}
'@

Add-Type -TypeDefinition $csharpCode -Language CSharp
[ContactPatcher]::PatchAll()
