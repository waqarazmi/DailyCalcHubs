param([int]$port = 15678)
$root = (Get-Location).Path
$listener = [System.Net.HttpListener]::new()
$listener.Prefixes.Add("http://localhost:$port/")
$listener.Start()
Write-Output "HTTP_SERVER_READY"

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
Write-Output "HTTP_SERVER_STOPPED"
