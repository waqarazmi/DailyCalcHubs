$key = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("cmVfWkthUmpaUVFfN2hldEVla0hZZmU4TlNGWm9xV0pRR0Vk"))
try {
    $headers = @{ "Authorization" = "Bearer $key" }
    $r = Invoke-WebRequest -Uri "https://api.resend.com/domains" -Headers $headers -UseBasicParsing
    Write-Output "Status: $($r.StatusCode)"
    Write-Output "Content: $($r.Content)"
} catch {
    $status = $_.Exception.Response.StatusCode.value__
    $stream = $_.Exception.Response.GetResponseStream()
    $reader = New-Object System.IO.StreamReader($stream)
    $resBody = $reader.ReadToEnd()
    Write-Output "Status: $status"
    Write-Output "Body: $resBody"
}
