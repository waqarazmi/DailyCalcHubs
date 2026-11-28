$port = 14567
$l = [System.Net.HttpListener]::new()
$l.Prefixes.Add("http://localhost:$port/")
$l.Start()
Write-Output "Started on $port"
$l.Stop()
$l.Close()
Write-Output "Closed successfully"
