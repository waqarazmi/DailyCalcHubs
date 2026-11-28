$c = Get-Content -Raw "scratch/run_comprehensive_nav_final_qa.ps1"
$c = $c.Replace('$ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait()', 'try { $ws.CloseAsync([System.Net.WebSockets.WebSocketCloseStatus]::NormalClosure, "Done", [System.Threading.CancellationToken]::None).Wait() } catch {}')
[System.IO.File]::WriteAllText("scratch/run_comprehensive_nav_final_qa.ps1", $c, [System.Text.Encoding]::UTF8)
Write-Output "Patched finally block"
