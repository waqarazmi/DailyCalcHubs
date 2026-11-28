$content = [System.IO.File]::ReadAllText("contact/index.html")

# 1. Add scroll-margin-top to .form-status
$target1 = "    .form-status {`r`n      display: none;`r`n      margin-top: 24px;`r`n      padding: 18px 22px;`r`n      border-radius: 12px;`r`n      font-size: 14px;`r`n      line-height: 1.6;`r`n    }"
$repl1 = "    .form-status {`r`n      display: none;`r`n      margin-top: 24px;`r`n      padding: 18px 22px;`r`n      border-radius: 12px;`r`n      font-size: 14px;`r`n      line-height: 1.6;`r`n      scroll-margin-top: 95px;`r`n    }"

if (-not $content.Contains($target1)) {
    $target1 = "    .form-status {`n      display: none;`n      margin-top: 24px;`n      padding: 18px 22px;`n      border-radius: 12px;`n      font-size: 14px;`n      line-height: 1.6;`n    }"
    $repl1 = "    .form-status {`n      display: none;`n      margin-top: 24px;`n      padding: 18px 22px;`n      border-radius: 12px;`n      font-size: 14px;`n      line-height: 1.6;`n      scroll-margin-top: 95px;`n    }"
}

if (-not $content.Contains($target1)) { throw "Target 1 not found in contact/index.html" }
$content = $content.Replace($target1, $repl1)

# 2. Add class="ai-verified-badge"
$target2 = '<span style="font-size: 11px; background: #dcfce7; color: #15803d; padding: 2px 8px; border-radius: 12px;">Verified Knowledge</span>'
$repl2 = '<span class="ai-verified-badge" style="font-size: 11px; background: #dcfce7; color: #15803d; padding: 2px 8px; border-radius: 12px;">Verified Knowledge</span>'

if (-not $content.Contains($target2)) { throw "Target 2 not found in contact/index.html" }
$content = $content.Replace($target2, $repl2)

# 3. Add automatic scroll to handleContactSubmit
$target3 = @"
        statusBox.innerHTML = htmlResponse;
        statusBox.style.display = 'block';

        // Clear form fields
        document.getElementById('contactForm').reset();
        renderLocalTicketHistory();
"@
$repl3 = @"
        statusBox.innerHTML = htmlResponse;
        statusBox.style.display = 'block';

        // Clear form fields
        document.getElementById('contactForm').reset();
        renderLocalTicketHistory();

        // Smooth scroll to confirmation card accounting for sticky header & reduced motion
        requestAnimationFrame(() => {
          const header = document.querySelector('.site-header');
          const headerHeight = header ? header.offsetHeight : 71;
          const targetOffset = headerHeight + 24;
          const boxRect = statusBox.getBoundingClientRect();
          const targetY = boxRect.top + window.pageYOffset - targetOffset;
          const prefersReduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
          window.scrollTo({
            top: Math.max(0, targetY),
            behavior: prefersReduced ? 'auto' : 'smooth'
          });
        });
"@

if ($content.Contains("`r`n")) {
    $target3 = $target3.Replace("`n", "`r`n")
    $repl3 = $repl3.Replace("`n", "`r`n")
}

if (-not $content.Contains($target3)) { throw "Target 3 not found in contact/index.html" }
$content = $content.Replace($target3, $repl3)

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText("contact/index.html", $content, $utf8NoBom)
Write-Output "contact/index.html updated successfully."
