$lines = [System.IO.File]::ReadAllLines("ar/contact/index.html")

$startIdx = -1
$endIdx = -1

for ($i = 0; $i -lt $lines.Length; $i++) {
    if ($lines[$i] -match "^\s*statusBox\.className = 'form-status success';") {
        if ($i -gt 1500) { # Catch block
            $startIdx = $i
        }
    }
    if ($startIdx -ne -1 -and $i -gt $startIdx -and $lines[$i] -match "^\s*renderLocalTicketHistory\(\);") {
        $endIdx = $i
        break
    }
}

Write-Output "startIdx: $startIdx ($($lines[$startIdx]))"
Write-Output "endIdx: $endIdx ($($lines[$endIdx]))"
