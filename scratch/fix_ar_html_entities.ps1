$csharpCode = @'
using System;
using System.IO;
using System.Text;
using System.Text.RegularExpressions;

public class UnicodeDecoder {
    public static string Decode(string input) {
        return Regex.Replace(input, @"\\u(?<val>[a-zA-Z0-9]{4})", m => {
            return ((char)Convert.ToInt32(m.Groups["val"].Value, 16)).ToString();
        });
    }

    public static void FixAr() {
        string path = "ar/contact/index.html";
        string text = File.ReadAllText(path, Encoding.UTF8);
        
        // Find the <p style="margin-bottom: 8px;">\u0634... and replace with real UTF-8 Arabic
        int idxP = text.IndexOf("<p style=\"margin-bottom: 8px;\">\\u");
        if (idxP != -1) {
            int idxPEnd = text.IndexOf("</p>", idxP);
            string encoded = text.Substring(idxP, (idxPEnd + 4) - idxP);
            string decoded = Decode(encoded);
            text = text.Substring(0, idxP) + decoded + text.Substring(idxPEnd + 4);
            File.WriteAllText(path, text, new UTF8Encoding(false));
            Console.WriteLine("Successfully decoded HTML Arabic in ar/contact/index.html");
        }
    }
}
'@

Add-Type -TypeDefinition $csharpCode -Language CSharp
[UnicodeDecoder]::FixAr()
