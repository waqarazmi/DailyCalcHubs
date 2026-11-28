$content = Get-Content -Raw -Encoding UTF8 "mobile-nav.js"
if ($content -match '(?s)(function initAboutUsDropdown\b.*?\n\})') {
    Write-Output $matches[1]
} else {
    Write-Output "function not found by regex"
}
