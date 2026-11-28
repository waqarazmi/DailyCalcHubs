$csharp = @'
using System;
using System.IO;
using System.Text;

public class TestPatchAr {
    public static void Run() {
        string path = "ar/contact/index.html";
        string text = File.ReadAllText(path, Encoding.UTF8);

        // Find try guidance block
        string guidanceStartMarker = "if (triage.isSafe && triage.groundedAnswer) {";
        int gStart = text.IndexOf(guidanceStartMarker);
        if (gStart == -1) throw new Exception("Guidance start not found");
        string guidanceEndMarker = "statusBox.innerHTML = htmlResponse;";
        int gEnd = text.IndexOf(guidanceEndMarker, gStart);
        if (gEnd == -1) throw new Exception("Guidance end not found");
        string guidanceBlock = text.Substring(gStart, gEnd - gStart);
        string fallbackGuidance = guidanceBlock.Replace("htmlResponse +=", "fallbackResponse +=");

        // Find scroll block
        string scrollStartMarker = "// Smooth scroll to confirmation card accounting for sticky header & reduced motion";
        int sStart = text.IndexOf(scrollStartMarker);
        if (sStart == -1) throw new Exception("Scroll start not found");
        string scrollEndMarker = "window.scrollTo({\r\n            top: Math.max(0, targetY),\r\n            behavior: prefersReduced ? 'auto' : 'smooth'\r\n          });\r\n        });";
        int sEnd = text.IndexOf(scrollEndMarker, sStart);
        if (sEnd == -1) {
            scrollEndMarker = "window.scrollTo({\n            top: Math.max(0, targetY),\n            behavior: prefersReduced ? 'auto' : 'smooth'\n          });\n        });";
            sEnd = text.IndexOf(scrollEndMarker, sStart);
        }
        if (sEnd == -1) throw new Exception("Scroll end not found");
        string scrollBlock = text.Substring(sStart, (sEnd + scrollEndMarker.Length) - sStart);

        // Find catch block target
        string catchMarker = "} catch (err) {";
        int cIdx = text.IndexOf(catchMarker);
        if (cIdx == -1) throw new Exception("Catch marker not found");

        string targetStart = "statusBox.className = 'form-status success';";
        int tStart = text.IndexOf(targetStart, cIdx);
        if (tStart == -1) throw new Exception("Target start not found in catch");

        string targetEnd = "renderLocalTicketHistory();";
        int tEnd = text.IndexOf(targetEnd, tStart);
        if (tEnd == -1) throw new Exception("Target end not found in catch");
        tEnd += targetEnd.Length;

        string originalCatchBlock = text.Substring(tStart, tEnd - tStart);

        // Build replacement
        int semiIdx = originalCatchBlock.IndexOf("`;");
        if (semiIdx == -1) throw new Exception("Semi not found");
        string headerPart = originalCatchBlock.Substring(0, semiIdx + 2);
        headerPart = headerPart.Replace("statusBox.innerHTML =", "let fallbackResponse =");

        string replacement = headerPart + "\r\n\r\n        " +
            fallbackGuidance.Trim() + "\r\n\r\n" +
            "        statusBox.innerHTML = fallbackResponse;\r\n" +
            "        statusBox.style.display = 'block';\r\n" +
            "        document.getElementById('contactForm').reset();\r\n" +
            "        renderLocalTicketHistory();\r\n\r\n        " +
            scrollBlock;

        string newText = text.Substring(0, tStart) + replacement + text.Substring(tEnd);
        var utf8NoBom = new UTF8Encoding(false);
        File.WriteAllText(path, newText, utf8NoBom);
        Console.WriteLine("SUCCESS: Wrote updated ar/contact/index.html");
    }
}
'@

Add-Type -TypeDefinition $csharp -Language CSharp
[TestPatchAr]::Run()
