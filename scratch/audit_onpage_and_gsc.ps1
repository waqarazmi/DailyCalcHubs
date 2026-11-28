[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$baseDir = (Get-Location).Path
$gscDir = "c:\Users\HP\.gemini\antigravity\scratch\DailyCalcHubs_Live\scratch\gsc_export_20261109"
$gscPages = Import-Csv (Join-Path $gscDir "Pages.csv") -Encoding UTF8

$repoFiles = Get-ChildItem -Path $baseDir -Recurse -Filter "*.html" | Where-Object { 
    $_.FullName -notlike "$baseDir\scratch\*" -and 
    $_.FullName -notlike "$baseDir\.git\*" 
}

$pageAuditList = @()

foreach ($f in $repoFiles) {
    $relPath = $f.FullName.Substring($baseDir.Length + 1).Replace("\", "/")
    $content = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8)

    # 1. Canonical
    $canonical = ""
    if ($content -match '<link\s+rel=["'']canonical["'']\s+href=["'']([^"'']+)["'']') { $canonical = $matches[1] }
    elseif ($content -match '<link\s+href=["'']([^"'']+)["'']\s+rel=["'']canonical["'']') { $canonical = $matches[1] }

    # 2. Title
    $title = ""
    if ($content -match '<title>([^<]+)</title>') { $title = $matches[1].Trim() }

    # 3. H1
    $h1 = ""
    if ($content -match '<h1[^>]*>([\s\S]*?)</h1>') {
        $rawH1 = $matches[1] -replace '<[^>]+>', ' ' -replace '\s+', ' '
        $h1 = $rawH1.Trim()
    }

    # 4. Meta Description
    $metaDesc = ""
    if ($content -match '<meta\s+name=["'']description["'']\s+content=["'']([^"'']+)["'']') { $metaDesc = $matches[1].Trim() }
    elseif ($content -match '<meta\s+content=["'']([^"'']+)["'']\s+name=["'']description["'']') { $metaDesc = $matches[1].Trim() }

    # 5. Meta Robots
    $robots = ""
    if ($content -match '<meta\s+name=["'']robots["'']\s+content=["'']([^"'']+)["'']') { $robots = $matches[1].Trim() }

    # 6. Lang
    $lang = "en"
    if ($content -match '<html\s+[^>]*lang=["'']([^"'']+)["'']') { $lang = $matches[1].Trim() }

    # 7. Internal Links count
    $intLinks = ([regex]::Matches($content, '<a\s+[^>]*href=["''](/[^"'']*)["'']')).Count

    # 8. Schema count
    $schemaCount = ([regex]::Matches($content, '<script\s+type=["'']application/ld\+json["'']')).Count

    # 9. Body Word Count estimate
    $bodyText = ""
    if ($content -match '<body[^>]*>([\s\S]*?)</body>') {
        $cleanBody = $matches[1] -replace '<script[\s\S]*?</script>', ' ' -replace '<style[\s\S]*?</style>', ' ' -replace '<[^>]+>', ' ' -replace '\s+', ' '
        $bodyText = $cleanBody.Trim()
    }
    $wordCount = if ($bodyText) { ($bodyText.Split(' ')).Count } else { 0 }

    # 10. GSC Performance Matching
    $gscMatch = $gscPages | Where-Object { $_.'Top pages'.Trim() -eq $canonical }
    $clicks = 0
    $impressions = 0
    $ctr = "0%"
    $pos = 0.0
    $hasGsc = $false

    if ($gscMatch) {
        $hasGsc = $true
        $clicks = [int]$gscMatch.Clicks
        $impressions = [int]$gscMatch.Impressions
        $ctr = $gscMatch.CTR
        $pos = [double]$gscMatch.Position
    }

    # 11. Status / Prioritization
    $status = ""
    $priority = ""

    if ($relPath -eq "404.html") {
        $status = "Excluded or non-indexable by design"
        $priority = "NO CHANGE REQUIRED (Standard 404)"
    } elseif (-not $hasGsc) {
        $status = "No visible GSC performance data"
        $priority = "INSUFFICIENT DATA"
    } else {
        $status = "Has GSC performance data"
        if ($clicks -gt 0 -and $pos -le 10) {
            $priority = "PROTECT (Top 10 ranking with proven clicks)"
        } elseif ($clicks -gt 0) {
            $priority = "PROTECT (Proven clicks)"
        } elseif ($impressions -ge 100 -and $pos -gt 20) {
            $priority = "HIGH-PRIORITY INVESTIGATION (High impressions, weak position)"
        } elseif ($impressions -ge 50 -and $ctr -eq "0%") {
            $priority = "HIGH-PRIORITY INVESTIGATION (Meaningful visibility, zero clicks)"
        } elseif ($impressions -ge 20) {
            $priority = "MEDIUM-PRIORITY OPPORTUNITY (Emerging visibility)"
        } else {
            $priority = "INSUFFICIENT DATA (< 20 impressions)"
        }
    }

    $pageAuditList += [ordered]@{
        RelPath = $relPath
        Canonical = $canonical
        Lang = $lang
        Title = $title
        TitleLength = $title.Length
        H1 = $h1
        MetaDesc = $metaDesc
        MetaDescLength = $metaDesc.Length
        Robots = $robots
        WordCount = $wordCount
        InternalLinks = $intLinks
        SchemaCount = $schemaCount
        HasGscData = $hasGsc
        Clicks = $clicks
        Impressions = $impressions
        CTR = $ctr
        Position = $pos
        GscStatus = $status
        Priority = $priority
    }
}

$pageAuditList | ConvertTo-Json -Depth 5 | Set-Content "scratch/page_complete_seo_audit.json" -Encoding UTF8

Write-Output "Audited all $($pageAuditList.Count) repository pages."

Write-Output "`n=== STATUS BREAKDOWN ==="
$pageAuditList | Group-Object -Property GscStatus | Select-Object Name, Count | Format-Table -AutoSize

Write-Output "`n=== PRIORITY BREAKDOWN ==="
$pageAuditList | Group-Object -Property Priority | Select-Object Name, Count | Format-Table -AutoSize
