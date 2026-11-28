$response = Invoke-WebRequest -Uri 'https://dailycalchubs.com/' -UseBasicParsing
Write-Output ("Status Code: " + $response.StatusCode)
Write-Output "=== RESPONSE HEADERS ==="
foreach ($k in $response.Headers.Keys) {
    Write-Output ("  {0,-30} : {1}" -f $k, $response.Headers[$k])
}

Write-Output ""
Write-Output "=== COOKIES SET BY SERVER ==="
Write-Output ("Cookies count: " + $response.BaseResponse.Cookies.Count)
foreach ($c in $response.BaseResponse.Cookies) {
    Write-Output ("  Cookie: " + $c.Name + " = " + $c.Value)
}
