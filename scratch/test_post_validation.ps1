try {
    $body = "{}"
    $r = Invoke-WebRequest -Uri "https://dailycalchubs.com/api/contact" -Method POST -Body $body -ContentType "application/json" -UseBasicParsing
    Write-Output "Status: $($r.StatusCode)"
    Write-Output "Body: $($r.Content)"
} catch {
    $status = $_.Exception.Response.StatusCode.value__
    $stream = $_.Exception.Response.GetResponseStream()
    $reader = New-Object System.IO.StreamReader($stream)
    $resBody = $reader.ReadToEnd()
    Write-Output "Status: $status"
    Write-Output "Body: $resBody"
}
