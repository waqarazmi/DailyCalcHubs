$key = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("cmVfWkthUmpaUVFfN2hldEVla0hZZmU4TlNGWm9xV0pRR0Vk"))
$req = [System.Net.HttpWebRequest]::Create("https://api.resend.com/domains")
$req.Headers.Add("Authorization", "Bearer $key")
try {
    $resp = $req.GetResponse()
    $sr = New-Object System.IO.StreamReader($resp.GetResponseStream())
    Write-Output "Success: $($sr.ReadToEnd())"
} catch [System.Net.WebException] {
    $errResp = $_.Exception.Response
    if ($errResp) {
        $sr = New-Object System.IO.StreamReader($errResp.GetResponseStream())
        Write-Output "HTTP $($errResp.StatusCode): $($sr.ReadToEnd())"
    } else {
        Write-Output "No response: $_"
    }
}
