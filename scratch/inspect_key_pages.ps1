[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$targets = @(
    "saudi-salary-calculator/eosb/index.html",
    "ar/saudi-salary-calculator/eosb/index.html",
    "travel-booking-calculator/flight-cost/index.html",
    "ar/travel-booking-calculator/flight-cost/index.html",
    "saudi-salary-calculator/index.html",
    "travel-booking-calculator/index.html"
)

foreach ($t in $targets) {
    Write-Output "======================================================="
    Write-Output "TARGET FILE: $t"
    Write-Output "======================================================="
    $content = [System.IO.File]::ReadAllText($t, [System.Text.Encoding]::UTF8)

    # Title
    if ($content -match '<title>([^<]+)</title>') { Write-Output "TITLE: $($matches[1].Trim())" }
    # Meta Desc
    if ($content -match '<meta\s+name=["'']description["'']\s+content=["'']([^"'']+)["'']') { Write-Output "META DESC: $($matches[1].Trim())" }
    # H1
    if ($content -match '<h1[^>]*>([\s\S]*?)</h1>') { 
        $h1 = $matches[1] -replace '<[^>]+>', ' ' -replace '\s+', ' '
        Write-Output "H1: $($h1.Trim())" 
    }
    # H2s
    $h2Matches = [regex]::Matches($content, '<h2[^>]*>([\s\S]*?)</h2>')
    Write-Output "H2 COUNT: $($h2Matches.Count)"
    foreach ($m in $h2Matches) {
        $h2 = $m.Groups[1].Value -replace '<[^>]+>', ' ' -replace '\s+', ' '
        Write-Output "  H2: $($h2.Trim())"
    }

    # Internal links inside content
    $links = [regex]::Matches($content, '<a\s+[^>]*href=["'']([^"'']+)["''][^>]*>([\s\S]*?)</a>')
    Write-Output "INTERNAL LINKS COUNT: $($links.Count)"
    Write-Output ""
}
