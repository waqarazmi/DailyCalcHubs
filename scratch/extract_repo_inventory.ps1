$baseDir = (Get-Location).Path
$allHtml = Get-ChildItem -Path $baseDir -Recurse -Filter "*.html" | Where-Object { 
    $_.FullName -notlike "$baseDir\scratch\*" -and 
    $_.FullName -notlike "$baseDir\.git\*" 
}

Write-Output "Tracked/Repository HTML count: $($allHtml.Count)"

$pagesData = @()

foreach ($f in $allHtml) {
    $relPath = $f.FullName.Substring($baseDir.Length + 1).Replace("\", "/")
    $content = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8)
    
    # Canonical
    $canonical = ""
    if ($content -match '<link\s+rel=["'']canonical["'']\s+href=["'']([^"'']+)["'']') {
        $canonical = $matches[1]
    } elseif ($content -match '<link\s+href=["'']([^"'']+)["'']\s+rel=["'']canonical["'']') {
        $canonical = $matches[1]
    }
    
    # Title
    $title = ""
    if ($content -match '<title>([^<]+)</title>') {
        $title = $matches[1].Trim()
    }
    
    # H1
    $h1 = ""
    if ($content -match '<h1[^>]*>([\s\S]*?)</h1>') {
        $rawH1 = $matches[1] -replace '<[^>]+>', ' ' -replace '\s+', ' '
        $h1 = $rawH1.Trim()
    }
    
    # Meta description
    $metaDesc = ""
    if ($content -match '<meta\s+name=["'']description["'']\s+content=["'']([^"'']+)["'']') {
        $metaDesc = $matches[1].Trim()
    } elseif ($content -match '<meta\s+content=["'']([^"'']+)["'']\s+name=["'']description["'']') {
        $metaDesc = $matches[1].Trim()
    }

    # Meta robots
    $robots = ""
    if ($content -match '<meta\s+name=["'']robots["'']\s+content=["'']([^"'']+)["'']') {
        $robots = $matches[1].Trim()
    }

    # Lang
    $lang = "en"
    if ($content -match '<html\s+[^>]*lang=["'']([^"'']+)["'']') {
        $lang = $matches[1].Trim()
    }

    # Hreflang alternates
    $hreflangs = @()
    $matchesH = [regex]::Matches($content, '<link\s+rel=["'']alternate["'']\s+hreflang=["'']([^"'']+)["'']\s+href=["'']([^"'']+)["'']')
    foreach ($m in $matchesH) {
        $hreflangs += "$($m.Groups[1].Value): $($m.Groups[2].Value)"
    }

    $pagesData += [ordered]@{
        RelPath = $relPath
        Canonical = $canonical
        Lang = $lang
        Title = $title
        H1 = $h1
        MetaDesc = $metaDesc
        Robots = $robots
        Hreflangs = $hreflangs
    }
}

$pagesData | ConvertTo-Json -Depth 5 | Set-Content "scratch/repo_html_inventory.json" -Encoding UTF8
Write-Output "Extracted inventory for $($pagesData.Count) HTML files to scratch/repo_html_inventory.json"
