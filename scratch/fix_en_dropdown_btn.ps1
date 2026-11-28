$path = "about/index.html"
$content = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)

$pattern = '(?s)(<div class="nav-dropdown-item category-dropdown-item" id="aboutUsDropdown">\s*<button[^>]*>\s*)<span>About Us</span>'
if ($content -match $pattern) {
    $content = [System.Text.RegularExpressions.Regex]::Replace($content, $pattern, '${1}<span>Company</span>')
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($path, $content, $utf8NoBom)
    Write-Output "Successfully replaced dropdown button span in about/index.html"
} else {
    throw "Could not match dropdown pattern!"
}
