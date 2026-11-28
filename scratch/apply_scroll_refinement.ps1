$csharp = @'
using System;
using System.IO;
using System.Text;

public class ScrollRefiner {
    private static string helperFunctions = @"
    // -------------------------------------------------------------
    // Refined Post-Submission Smooth Scrolling
    // -------------------------------------------------------------
    function smoothScrollTo(targetY, duration) {
      if (window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
        window.scrollTo(0, targetY);
        return;
      }

      const startY = window.pageYOffset;
      const distance = targetY - startY;
      if (Math.abs(distance) < 2) return;

      const dur = duration || 750;
      const startTime = performance.now();
      let animId = null;

      function cancel() {
        if (animId) {
          cancelAnimationFrame(animId);
          animId = null;
        }
        window.removeEventListener('wheel', cancel);
        window.removeEventListener('touchstart', cancel);
      }

      window.addEventListener('wheel', cancel, { passive: true });
      window.addEventListener('touchstart', cancel, { passive: true });

      function step(currentTime) {
        const elapsed = currentTime - startTime;
        const progress = Math.min(elapsed / dur, 1);
        // Natural cubic ease-out curve
        const ease = 1 - Math.pow(1 - progress, 3);
        window.scrollTo(0, Math.round(startY + (distance * ease)));

        if (progress < 1) {
          animId = requestAnimationFrame(step);
        } else {
          cancel();
        }
      }

      animId = requestAnimationFrame(step);
    }

    function scrollToConfirmation(statusBox) {
      if (!statusBox) return;

      requestAnimationFrame(() => {
        // Measure cumulative sticky obstruction (header + breadcrumbs)
        const header = document.querySelector('.site-header');
        const breadcrumbs = document.querySelector('.breadcrumbs-section, .breadcrumbs-bar, .breadcrumb-bar');
        let stickyBottom = 0;

        if (header) {
          const hCs = window.getComputedStyle(header);
          if (hCs.position === 'sticky' || hCs.position === 'fixed') {
            stickyBottom = Math.max(stickyBottom, header.getBoundingClientRect().bottom);
          }
        }
        if (breadcrumbs) {
          const bCs = window.getComputedStyle(breadcrumbs);
          if (bCs.position === 'sticky' || bCs.position === 'fixed') {
            stickyBottom = Math.max(stickyBottom, breadcrumbs.getBoundingClientRect().bottom);
          }
        }
        if (stickyBottom <= 0) {
          const hH = header ? header.offsetHeight : 71;
          const bH = breadcrumbs ? breadcrumbs.offsetHeight : 46;
          stickyBottom = hH + bH;
        }

        const isDesktop = window.innerWidth >= 768;
        const availableHeight = window.innerHeight - stickyBottom;
        const cardHeight = statusBox.offsetHeight;

        let topCushion = 20;
        if (isDesktop) {
          // Leave 56-70px of comfortable breathing space below sticky elements on desktop
          topCushion = 64;
        } else {
          // On mobile, keep heading and Ticket ID visible without being covered by either sticky element
          if (cardHeight + 40 < availableHeight) {
            topCushion = Math.min(Math.max(Math.round((availableHeight - cardHeight) / 3), 20), 40);
          } else {
            topCushion = 20;
          }
        }

        const targetOffset = stickyBottom + topCushion;
        const boxRect = statusBox.getBoundingClientRect();
        const targetY = Math.max(0, Math.round(boxRect.top + window.pageYOffset - targetOffset));

        smoothScrollTo(targetY, 750);
      });
    }";

    public static void RefineFile(string path) {
        string text = File.ReadAllText(path, Encoding.UTF8);
        bool isCrlf = text.Contains("\r\n");
        string eol = isCrlf ? "\r\n" : "\n";

        // Find the two RAF scroll blocks
        string targetRafPattern = "requestAnimationFrame(() => {\r\n          const header = document.querySelector('.site-header');\r\n          const headerHeight = header ? header.offsetHeight : 71;\r\n          const targetOffset = headerHeight + 24;\r\n          const boxRect = statusBox.getBoundingClientRect();\r\n          const targetY = boxRect.top + window.pageYOffset - targetOffset;\r\n          const prefersReduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;\r\n          window.scrollTo({\r\n            top: Math.max(0, targetY),\r\n            behavior: prefersReduced ? 'auto' : 'smooth'\r\n          });\r\n        });";

        if (!isCrlf) {
            targetRafPattern = targetRafPattern.Replace("\r\n", "\n");
        }

        string replacementCall = "scrollToConfirmation(statusBox);";

        // Replace both occurrences
        int idx1 = text.IndexOf(targetRafPattern);
        if (idx1 == -1) throw new Exception("First RAF target not found in " + path);
        text = text.Substring(0, idx1) + replacementCall + text.Substring(idx1 + targetRafPattern.Length);

        int idx2 = text.IndexOf(targetRafPattern);
        if (idx2 == -1) throw new Exception("Second RAF target not found in " + path);
        text = text.Substring(0, idx2) + replacementCall + text.Substring(idx2 + targetRafPattern.Length);

        // Now append helper functions after handleContactSubmit
        // Look for submitBtn.disabled = false; ... }
        string submitEndMarker = "submitBtn.disabled = false;";
        int sIdx = text.IndexOf(submitEndMarker);
        if (sIdx == -1) throw new Exception("submitEndMarker not found in " + path);

        // Find closing brace of handleContactSubmit function
        int funcCloseBrace = text.IndexOf(eol + "    }", sIdx);
        if (funcCloseBrace == -1) throw new Exception("Function close brace not found in " + path);
        funcCloseBrace += (eol + "    }").Length;

        string adjustedHelpers = helperFunctions;
        if (!isCrlf) {
            adjustedHelpers = adjustedHelpers.Replace("\r\n", "\n");
        }

        text = text.Substring(0, funcCloseBrace) + eol + adjustedHelpers + text.Substring(funcCloseBrace);

        var utf8NoBom = new UTF8Encoding(false);
        File.WriteAllText(path, text, utf8NoBom);
        Console.WriteLine("SUCCESS: Refined " + path);
    }
}
'@

Add-Type -TypeDefinition $csharp -Language CSharp
[ScrollRefiner]::RefineFile("contact/index.html")
[ScrollRefiner]::RefineFile("ar/contact/index.html")
