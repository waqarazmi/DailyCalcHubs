$path = "contact/index.html"
$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
$content = [System.IO.File]::ReadAllText($path, $utf8NoBom)

# Block 1: Submission handler update
$target1 = @"
      // Build professional auto-reply email text (sent directly to visitor via FormSubmit)
      const autoReplyText = `Hello `${name},\n\nThank you for contacting DailyCalcHubs.\n\nWe’ve received your message (Ticket ID: `${ticketId}) regarding "${subject}" and will review your inquiry.\n\nWe aim to respond within 1 business day.\n\nIf your message concerns a calculator result, please include the relevant calculator name and details so we can review it accurately.\n\nThank you,\nDailyCalcHubs Support\nhttps://dailycalchubs.com/`;

      // Build structured payload for FormSubmit
      const payload = {
        name: sanitizeInput(name),
        email: sanitizeInput(email),
        ticket_id: ticketId,
        submission_time: timestampAST,
        category: sanitizeInput(category),
        subject: sanitizeInput(subject),
        ai_triage_classification: triage.classification,
        triage_risk_level: triage.riskLevel,
        review_status: triage.isSafe ? 'Auto-Responded (Review within 1 business day if needed)' : 'Needs Human Review (Sensitive / Non-Automated Query)',
        message: message,
        _subject: `New DailyCalcHubs Contact Request — `${category} [`${triage.badge}] (`${ticketId})`,
        _template: 'table',
        _captcha: 'false',
        _autoresponse: autoReplyText
      };

      try {
        // Dispatch to DailyCalcHubs Cloudflare Serverless Helpdesk API
        const response = await fetch('/api/contact', {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json'
          },
          body: JSON.stringify({
            name: sanitizeInput(name),
            email: sanitizeInput(email),
            ticket_id: ticketId,
            submission_time: timestampAST,
            category: sanitizeInput(category),
            subject: sanitizeInput(subject),
            message: message,
            triage_topic: triage.isSafe && triage.groundedAnswer ? triage.topic : null,
            grounded_answer: triage.isSafe && triage.groundedAnswer ? triage.groundedAnswer : null,
            guide_url: triage.isSafe && triage.guideUrl ? triage.guideUrl : null,
            guide_name: triage.isSafe && triage.guideName ? triage.guideName : null,
            lang: 'en'
          })
        });

        // Record submission timestamp for anti-spam
        localStorage.setItem('dch_last_contact_time', String(nowMs));

        // Save ticket locally for visitor reference
        saveLocalTicket({
          id: ticketId,
          date: timestampAST,
          category: category,
          subject: subject,
          status: triage.isSafe ? 'Auto-Responded' : 'Needs Review',
          isSafe: triage.isSafe
        });

        // Render success UI with grounded guidance or human-review escalation banner
        statusBox.className = 'form-status success';
        let htmlResponse = `
          <div class="status-badge-row">
            <div><i class="fas fa-circle-check"></i> <strong>Message received successfully.</strong></div>
            <span class="ticket-id-tag">Ticket: `${ticketId}</span>
          </div>
          <p style="margin-bottom: 8px;">Thank you for contacting DailyCalcHubs. An automatic confirmation has been sent to your email (<strong>`${sanitizeInput(email)}</strong>).</p>
          <p style="margin-bottom: 0;">We aim to respond within 1 business day when further review is required.</p>
        `;
"@

$replace1 = @"
      try {
        // Dispatch to DailyCalcHubs Cloudflare Serverless Helpdesk API
        const response = await fetch('/api/contact', {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json'
          },
          body: JSON.stringify({
            name: sanitizeInput(name),
            email: sanitizeInput(email),
            ticket_id: ticketId,
            submission_time: timestampAST,
            category: sanitizeInput(category),
            subject: sanitizeInput(subject),
            message: message,
            triage_topic: triage.isSafe && triage.groundedAnswer ? triage.topic : null,
            grounded_answer: triage.isSafe && triage.groundedAnswer ? triage.groundedAnswer : null,
            guide_url: triage.isSafe && triage.guideUrl ? triage.guideUrl : null,
            guide_name: triage.isSafe && triage.guideName ? triage.guideName : null,
            lang: 'en'
          })
        });

        const resData = await response.json();
        if (!response.ok || !resData.success) {
          throw new Error(resData.error || 'Server error processing request');
        }

        // Record submission timestamp for anti-spam
        localStorage.setItem('dch_last_contact_time', String(nowMs));

        // Save ticket locally for visitor reference
        saveLocalTicket({
          id: ticketId,
          date: timestampAST,
          category: category,
          subject: subject,
          status: triage.isSafe ? 'Auto-Responded' : 'Needs Review',
          isSafe: triage.isSafe
        });

        // Render success UI with grounded guidance or human-review escalation banner
        statusBox.className = 'form-status success';
        let htmlResponse = `
          <div class="status-badge-row">
            <div><i class="fas fa-circle-check"></i> <strong>Message received successfully.</strong></div>
            <span class="ticket-id-tag">Ticket: `${ticketId}</span>
          </div>
          <p style="margin-bottom: 8px;">Thank you for contacting DailyCalcHubs. An automatic confirmation has been dispatched immediately to your email (<strong>`${sanitizeInput(email)}</strong>). Actual delivery time to your inbox may vary depending on your email provider.</p>
          <p style="margin-bottom: 0;">We aim to respond within 1 business day when further review is required.</p>
        `;
"@

# Block 2: Ticket history renderer with getStatusMeta
$target2 = @"
        listDiv.innerHTML = history.map(item => `
          <div class="ticket-history-item">
            <div>
              <strong>`${item.id}</strong> — <span style="color: #64748b;">`${item.category}</span>
              <div style="font-size: 11.5px; color: #94a3b8;">`${item.date}</div>
            </div>
            <span style="font-size: 11px; font-weight: 700; padding: 2px 8px; border-radius: 10px; background: `${item.status === 'Needs Review' ? '#fef3c7; color: #92400e;' : '#ecfdf5; color: #065f46;'}">
              `${item.status}
            </span>
          </div>
        `).join('');
"@

$replace2 = @"
        listDiv.innerHTML = history.map(item => {
          const meta = getStatusMeta(item.status, 'en');
          return `
          <div class="ticket-history-item">
            <div>
              <strong>`${item.id}</strong> — <span style="color: #64748b;">`${item.category}</span>
              <div style="font-size: 11.5px; color: #94a3b8;">`${item.date}</div>
            </div>
            <span class="ticket-status-badge `${meta.cssClass}">
              `${meta.label}
            </span>
          </div>
        `;
        }).join('');
"@

# Helper function definition to add before renderLocalTicketHistory
$targetHelper = "    function renderLocalTicketHistory() {"
$replaceHelper = @"
    function getStatusMeta(status, lang) {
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

    function renderLocalTicketHistory() {
"@

# Apply replacements with CRLF normalization
function Normalize-Text($t) { return $t.Replace("`r`n", "`n").Replace("`n", "`r`n") }

$c = $content
$c = $c.Replace((Normalize-Text $target1), (Normalize-Text $replace1))
$c = $c.Replace((Normalize-Text $target2), (Normalize-Text $replace2))
$c = $c.Replace((Normalize-Text $targetHelper), (Normalize-Text $replaceHelper))

if ($c -ne $content) {
    [System.IO.File]::WriteAllText($path, $c, $utf8NoBom)
    Write-Output "SUCCESS: contact/index.html updated cleanly."
} else {
    Write-Error "Failed to match and replace targets in contact/index.html"
}
