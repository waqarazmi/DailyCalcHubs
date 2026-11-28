$filePath = "ar/about/index.html"
$bytes = [System.IO.File]::ReadAllBytes($filePath)
$text = [System.Text.Encoding]::UTF8.GetString($bytes)

$oldSpan = '<a href="/ar/contact/" class="category-dropdown-link" role="menuitem">' + "`r`n" + '                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">' + [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u062a\u0635\u0644\u0020\u0628\u0646\u0627") + '</span>'

$newSpan = '<a href="/ar/contact/" class="category-dropdown-link" role="menuitem">' + "`r`n" + '                <span class="category-dropdown-bullet"></span><span class="category-dropdown-text">' + [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u062a\u0648\u0627\u0635\u0644\u0020\u0648\u0627\u0644\u062f\u0639\u0645") + '</span>'

if (-not $text.Contains($oldSpan)) {
    Write-Error "oldSpan not found in ar/about/index.html"
    exit 1
}

$text = $text.Replace($oldSpan, $newSpan)

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($filePath, $text, $utf8NoBom)
Write-Output "Successfully updated ar/about/index.html dropdown text cleanly"
