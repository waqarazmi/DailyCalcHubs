[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$html = [System.IO.File]::ReadAllText("travel-booking-calculator/index.html", [System.Text.Encoding]::UTF8)

Write-Output "=== TRAVEL HUB CHILD LINKS ==="
$matchesLinks = [regex]::Matches($html, '<a\s+[^>]*href=["'']([^"'']+)["''][^>]*>([\s\S]*?)</a>')
foreach ($m in $matchesLinks) {
    $href = $m.Groups[1].Value
    if ($href -like "/*" -or $href -like "./*") {
        $anchor = ($m.Groups[2].Value -replace '<[^>]+>', ' ').Trim()
        if ($anchor -and $anchor.Length -lt 60) {
            Write-Output "Link: $href | Anchor: $anchor"
        }
    }
}
