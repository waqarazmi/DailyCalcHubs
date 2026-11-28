$content = Get-Content -Raw -Encoding UTF8 "ar/about/index.html"
$lines = $content -split "`r?`n"
for ($i = 0; $i -lt $lines.Length; $i++) {
    if ($lines[$i] -match [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u062a\u0635\u0644\u0020\u0628\u0646\u0627")) {
        Write-Output "$($i+1): $($lines[$i])"
    }
}
