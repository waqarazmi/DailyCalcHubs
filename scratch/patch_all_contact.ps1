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
        string start2 = "<p style=\"margin-bottom: 8px;\">Thank you for contacting DailyCalcHubs.";
        string end2 = "An automatic confirmation has been sent to your email (<strong>${sanitizeInput(email)}</strong>).</p>";
        string repl2 = "<p style=\"margin-bottom: 8px;\">Thank you for contacting DailyCalcHubs. An automatic confirmation has been dispatched immediately to your email (<strong>${sanitizeInput(email)}</strong>). Actual delivery time to your inbox may vary depending on your email provider.</p>";
        text = ReplaceBetween(text, start2, end2, repl2);

        // 3. Add getStatusMeta before renderLocalTicketHistory
        string helperDef = @"    function getStatusMeta(status, lang) {
      const s = String(status || '').trim();
      if (s === 'Needs Review' || s === 'تحتاج إلى مراجعة' || s.includes('مراجعة') || s.includes('المراجعة')) {
        return {
          cssClass: 'ticket-status-review',
          label: lang === 'ar' ? 'تحتاج إلى مراجعة' : 'Needs Review'
        };
      }
      if (s === 'Auto-Responded' || s === 'تم الرد تلقائياً' || s.includes('تلقائي') || s.includes('الآلي') || s.includes('مُجاب')) {
        return {
          cssClass: 'ticket-status-auto',
          label: lang === 'ar' ? 'تم الرد تلقائياً' : 'Auto-Responded'
        };
      }
      return {
        cssClass: 'ticket-status-neutral',
        label: lang === 'ar' ? (s === 'Received' ? 'تم الاستلام' : (s || 'تم الاستلام')) : (s === 'تم الاستلام' ? 'Received' : (s || 'Received'))
      };
    }

    function renderLocalTicketHistory() {";

        if (!text.Contains("function getStatusMeta(")) {
            text = text.Replace("function renderLocalTicketHistory() {", helperDef);
        }

        // 4. Update badge map rendering
        string startMap = "listDiv.innerHTML = history.map(item => `";
        string endMap = "`).join('');";
        string replMap = @"listDiv.innerHTML = history.map(item => {
          const meta = getStatusMeta(item.status, 'en');
          return `
          <div class=""ticket-history-item"">
            <div>
              <strong>${item.id}</strong> — <span style=""color: #64748b;"">${item.category}</span>
              <div style=""font-size: 11.5px; color: #94a3b8;"">${item.date}</div>
            </div>
            <span class=""ticket-status-badge ${meta.cssClass}"">
              ${meta.label}
            </span>
          </div>
        `;
        }).join('');";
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
        string startStatus = "status: triage.isSafe ? 'تم الإرشاد الآلي' : 'قيد المراجعة البشرية',";
        string replStatus = "status: triage.isSafe ? 'Auto-Responded' : 'Needs Review',";
        if (text.Contains(startStatus)) {
            text = text.Replace(startStatus, replStatus);
        }

        // 3. Update confirmation wording
        string start2 = "<p style=\"margin-bottom: 8px;\">شكراً لتواصلك معنا.";
        string end2 = "تم إرسال تأكيد تلقائي إلى بريدك الإلكتروني (<strong>${sanitizeInput(email)}</strong>).</p>";
        string repl2 = "<p style=\"margin-bottom: 8px;\">شكراً لتواصلك معنا. تم إرسال تأكيد تلقائي فوراً إلى بريدك الإلكتروني (<strong>${sanitizeInput(email)}</strong>)، وقد يختلف وقت وصوله إلى صندوق الوارد بحسب مزود البريد لديك.</p>";
        text = ReplaceBetween(text, start2, end2, repl2);

        // 4. Add getStatusMeta before renderLocalTicketHistory
        string helperDef = @"    function getStatusMeta(status, lang) {
      const s = String(status || '').trim();
      if (s === 'Needs Review' || s === 'تحتاج إلى مراجعة' || s.includes('مراجعة') || s.includes('المراجعة')) {
        return {
          cssClass: 'ticket-status-review',
          label: lang === 'ar' ? 'تحتاج إلى مراجعة' : 'Needs Review'
        };
      }
      if (s === 'Auto-Responded' || s === 'تم الرد تلقائياً' || s.includes('تلقائي') || s.includes('الآلي') || s.includes('مُجاب')) {
        return {
          cssClass: 'ticket-status-auto',
          label: lang === 'ar' ? 'تم الرد تلقائياً' : 'Auto-Responded'
        };
      }
      return {
        cssClass: 'ticket-status-neutral',
        label: lang === 'ar' ? (s === 'Received' ? 'تم الاستلام' : (s || 'تم الاستلام')) : (s === 'تم الاستلام' ? 'Received' : (s || 'Received'))
      };
    }

    function renderLocalTicketHistory() {";

        if (!text.Contains("function getStatusMeta(")) {
            text = text.Replace("function renderLocalTicketHistory() {", helperDef);
        }

        // 5. Update badge map rendering
        string startMap = "listDiv.innerHTML = history.map(item => `";
        string endMap = "`).join('');";
        string replMap = @"listDiv.innerHTML = history.map(item => {
          const meta = getStatusMeta(item.status, 'ar');
          return `
          <div class=""ticket-history-item"">
            <div>
              <strong>${item.id}</strong> — <span style=""color: #64748b;"">${item.category}</span>
              <div style=""font-size: 11.5px; color: #94a3b8;"">${item.date}</div>
            </div>
            <span class=""ticket-status-badge ${meta.cssClass}"">
              ${meta.label}
            </span>
          </div>
        `;
        }).join('');";
        text = ReplaceBetween(text, startMap, endMap, replMap);

        File.WriteAllText(path, text, new UTF8Encoding(false));
        Console.WriteLine("SUCCESS: Patched ar/contact/index.html");
    }
}
'@

Add-Type -TypeDefinition $csharpCode -Language CSharp
[ContactPatcher]::PatchAll()
