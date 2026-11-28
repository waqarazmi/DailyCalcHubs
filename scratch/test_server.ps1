$port = 8088
$root = (Get-Location).Path

$serverScript = {
    param($port, $root)
    $listener = [System.Net.HttpListener]::new()
    $listener.Prefixes.Add("http://localhost:$port/")
    $listener.Start()
    while ($listener.IsListening) {
        $context = $listener.GetContext()
        $req = $context.Request
        $res = $context.Response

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
}

$job = Start-Job -ScriptBlock $serverScript -ArgumentList @($port, $root)
Start-Sleep -Seconds 1

try {
    $res1 = Invoke-WebRequest -Uri "http://localhost:$port/contact/" -UseBasicParsing
    $res2 = Invoke-WebRequest -Uri "http://localhost:$port/ar/contact/" -UseBasicParsing
    $res3 = Invoke-WebRequest -Uri "http://localhost:$port/theme.css" -UseBasicParsing
    Write-Output "EN status: $($res1.StatusCode), length: $($res1.Content.Length)"
    Write-Output "AR status: $($res2.StatusCode), length: $($res2.Content.Length)"
    Write-Output "CSS status: $($res3.StatusCode), length: $($res3.Content.Length)"
} finally {
    Stop-Job $job -Force -ErrorAction SilentlyContinue
    Remove-Job $job -Force -ErrorAction SilentlyContinue
}
