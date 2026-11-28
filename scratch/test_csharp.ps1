$csharpCode = @"
using System;
using System.IO;
using System.Text;

public class CodePatcher {
    public static bool Patch(string path, string target, string replacement) {
        string text = File.ReadAllText(path, Encoding.UTF8);
        if (!text.Contains(target)) return false;
        text = text.Replace(target, replacement);
        File.WriteAllText(path, text, new UTF8Encoding(false));
        return true;
    }
}
"@

Add-Type -TypeDefinition $csharpCode -Language CSharp
Write-Output "Compiled CodePatcher successfully."
