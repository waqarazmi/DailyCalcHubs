try {
    $r = Invoke-WebRequest -Uri 'https://dailycalchubs.com/api/geo' -UseBasicParsing
    Write-Host "Status:" $r.StatusCode
    Write-Host "Content:" $r.Content
    Write-Host "Headers:"
    $r.Headers.Keys | ForEach-Object { Write-Host "  $_ : $($r.Headers[$_])" }
} catch {
    Write-Host "Error:" $_
}

try {
    $om = (Invoke-WebRequest -Uri 'https://dailycalchubs.com/owner-mode.js' -UseBasicParsing).Content
    $hasSendGtag = $om.Contains("function sendGtag()")
    $hasDenyByRegion = $om.Contains("denied_by_region")
    Write-Host "`nowner-mode.js check:"
    Write-Host "  hasSendGtag: $hasSendGtag"
    Write-Host "  hasDenyByRegion: $hasDenyByRegion"
} catch {
    Write-Host "Error fetching owner-mode.js:" $_
}
