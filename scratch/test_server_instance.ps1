param([int]$port = 16555)
$root = "C:\Users\HP\.gemini\antigravity\scratch\DailyCalcHubs_Live"
$listener = [System.Net.HttpListener]::new()
$listener.Prefixes.Add("http://localhost:$port/")
$listener.Start()

$currentSimGeo = "XX"

while ($listener.IsListening) {
    try {
        $context = $listener.GetContext()
    } catch {
        break
    }
    $req = $context.Request
    $res = $context.Response

    if ($req.Url.AbsolutePath -eq "/quit") {
        $b = [System.Text.Encoding]::UTF8.GetBytes("Bye")
        $res.ContentLength64 = $b.Length
        $res.OutputStream.Write($b, 0, $b.Length)
        $res.OutputStream.Close()
        break
    }

    if ($req.Url.AbsolutePath -eq "/set-geo") {
        $g = $req.QueryString["geo"]
        if ($g) { $currentSimGeo = $g }
        $b = [System.Text.Encoding]::UTF8.GetBytes("Geo set to $currentSimGeo")
        $res.ContentLength64 = $b.Length
        $res.OutputStream.Write($b, 0, $b.Length)
        $res.OutputStream.Close()
        continue
    }

    if ($req.Url.AbsolutePath -eq "/api/geo") {
        if ($req.HttpMethod -eq "OPTIONS") {
            $res.StatusCode = 204
            $res.Headers.Add("Access-Control-Allow-Origin", $req.Url.GetLeftPart([System.UriPartial]::Authority))
            $res.Headers.Add("Access-Control-Allow-Methods", "GET, OPTIONS")
            $res.OutputStream.Close()
            continue
        }
        if ($req.HttpMethod -ne "GET") {
            $res.StatusCode = 405
            $b = [System.Text.Encoding]::UTF8.GetBytes('{"error":"Method not allowed"}')
            $res.ContentType = "application/json"
            $res.ContentLength64 = $b.Length
            $res.OutputStream.Write($b, 0, $b.Length)
            $res.OutputStream.Close()
            continue
        }
        $res.ContentType = "application/json; charset=utf-8"
        $res.Headers.Add("Cache-Control", "private, no-cache, no-store, must-revalidate")
        $res.Headers.Add("Access-Control-Allow-Origin", $req.Url.GetLeftPart([System.UriPartial]::Authority))
        $json = '{"country":"' + $currentSimGeo + '"}'
        $b = [System.Text.Encoding]::UTF8.GetBytes($json)
        $res.ContentLength64 = $b.Length
        $res.OutputStream.Write($b, 0, $b.Length)
        $res.OutputStream.Close()
        continue
    }

    $urlPath = $req.Url.AbsolutePath
    if ($urlPath.EndsWith("/")) {
        $filePath = Join-Path $root ($urlPath.TrimStart('/') + "index.html")
    } else {
        $filePath = Join-Path $root $urlPath.TrimStart('/')
        if (-not (Test-Path $filePath) -and (Test-Path (Join-Path $filePath "index.html"))) {
            $filePath = Join-Path $filePath "index.html"
        }
    }

    if (Test-Path $filePath -PathType Leaf) {
        $bytes = [System.IO.File]::ReadAllBytes($filePath)
        if ($filePath.EndsWith(".html")) { $res.ContentType = "text/html; charset=utf-8" }
        elseif ($filePath.EndsWith(".css")) { $res.ContentType = "text/css; charset=utf-8" }
        elseif ($filePath.EndsWith(".js")) { $res.ContentType = "application/javascript; charset=utf-8" }
        $res.ContentLength64 = $bytes.Length
        $res.OutputStream.Write($bytes, 0, $bytes.Length)
    } else {
        $res.StatusCode = 404
        $b = [System.Text.Encoding]::UTF8.GetBytes("Not Found")
        $res.OutputStream.Write($b, 0, $b.Length)
    }
    $res.OutputStream.Close()
}
$listener.Stop()
$listener.Close()