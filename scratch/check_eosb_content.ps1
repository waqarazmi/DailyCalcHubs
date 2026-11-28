[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$html = [System.IO.File]::ReadAllText("saudi-salary-calculator/eosb/index.html", [System.Text.Encoding]::UTF8)

Write-Output "=== EOSB CONTENT INSPECTION (Article 84 & 85) ==="
[regex]::Matches($html, '<h[23][^>]*>([\s\S]*?)</h[23]>') | ForEach-Object {
    Write-Output "Heading: $(($_.Groups[1].Value -replace '<[^>]+>', ' ').Trim())"
}

# Check how resignation is explained
if ($html -match 'Article\s+85[\s\S]*?</p>') {
    Write-Output "`nArticle 85 mention:"
    Write-Output ($matches[0] -replace '<[^>]+>', ' ').Trim()
}
