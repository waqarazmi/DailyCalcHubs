$guid = [System.Guid]::NewGuid().ToString("N")
$jsUrl = "https://dailycalchubs.com/mobile-nav.js?v=$guid"
$resp = Invoke-WebRequest -Uri $jsUrl -UseBasicParsing
if ($resp.Content.IndexOf("aboutGroupEn") -ge 0) {
    Write-Output "SUCCESS: 'aboutGroupEn' is LIVE in mobile-nav.js on Cloudflare edge!"
} else {
    Write-Output "mobile-nav.js does not yet have aboutGroupEn"
}

$themeUrl = "https://dailycalchubs.com/theme.css?v=$guid"
$respTheme = Invoke-WebRequest -Uri $themeUrl -UseBasicParsing
if ($respTheme.Content.IndexOf(".about-hub-link.active::after") -ge 0) {
    Write-Output "SUCCESS: '.about-hub-link.active::after' is LIVE in theme.css on Cloudflare edge!"
} else {
    Write-Output "theme.css does not yet have .about-hub-link.active::after"
}
