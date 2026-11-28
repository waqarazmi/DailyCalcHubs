try {
    $r = Invoke-WebRequest -Uri "https://dailycalchubs.com/api/contact" -Method OPTIONS -UseBasicParsing
    Write-Output "Status: $($r.StatusCode)"
    Write-Output "Headers:"
    $r.Headers | Out-String | Write-Output
} catch {
    Write-Output "Error: $_"
}
