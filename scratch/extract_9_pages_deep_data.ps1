[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$targetRelPaths = @(
    "travel-booking-calculator/index.html",
    "travel-booking-calculator/expense-split/index.html",
    "saudi-salary-calculator/index.html",
    "saudi-salary-calculator/eosb/index.html",
    "saudi-remittance-calculator/sar-to-inr/index.html",
    "everyday-smart-calculator/fuel-cost-calculator/index.html",
    "saudi-salary-calculator/salary-increment/index.html",
    "saudi-remittance-calculator/remittance-fee/index.html",
    "ar/terms/index.html"
)

$gscPages = Import-Csv "scratch/gsc_export_20261109/Pages.csv" -Encoding UTF8
$queriesData = Get-Content "scratch/queries_complete_analysis.json" -Raw -Encoding UTF8 | ConvertFrom-Json

$deepAudit = @()

foreach ($rel in $targetRelPaths) {
    $filePath = $rel.Replace('/', '\')
    $content = [System.IO.File]::ReadAllText($filePath, [System.Text.Encoding]::UTF8)

    # Canonical
    $canonical = ""
    if ($content -match '<link\s+rel=["'']canonical["'']\s+href=["'']([^"'']+)["'']') { $canonical = $matches[1] }
    elseif ($content -match '<link\s+href=["'']([^"'']+)["'']\s+rel=["'']canonical["'']') { $canonical = $matches[1] }

    # GSC Page Metrics
    $gscMatch = $gscPages | Where-Object { $_.'Top pages'.Trim() -eq $canonical }
    $clicks = if ($gscMatch) { [int]$gscMatch.Clicks } else { 0 }
    $impressions = if ($gscMatch) { [int]$gscMatch.Impressions } else { 0 }
    $ctr = if ($gscMatch) { $gscMatch.CTR } else { "0%" }
    $pos = if ($gscMatch) { [double]$gscMatch.Position } else { 0.0 }

    # On-Page Elements
    $title = if ($content -match '<title>([^<]+)</title>') { $matches[1].Trim() } else { "" }
    $metaDesc = if ($content -match '<meta\s+name=["'']description["'']\s+content=["'']([^"'']+)["'']') { $matches[1].Trim() }
                elseif ($content -match '<meta\s+content=["'']([^"'']+)["'']\s+name=["'']description["'']') { $matches[1].Trim() } else { "" }
    $h1 = if ($content -match '<h1[^>]*>([\s\S]*?)</h1>') { ($matches[1] -replace '<[^>]+>', ' ' -replace '\s+', ' ').Trim() } else { "" }

    # Headings
    $h2s = @()
    foreach ($m in [regex]::Matches($content, '<h2[^>]*>([\s\S]*?)</h2>')) {
        $h2s += ($m.Groups[1].Value -replace '<[^>]+>', ' ' -replace '\s+', ' ').Trim()
    }
    $h3s = @()
    foreach ($m in [regex]::Matches($content, '<h3[^>]*>([\s\S]*?)</h3>')) {
        $h3s += ($m.Groups[1].Value -replace '<[^>]+>', ' ' -replace '\s+', ' ').Trim()
    }

    # Internal links & anchors inside main content
    $links = @()
    foreach ($m in [regex]::Matches($content, '<a\s+[^>]*href=["''](/[^"'']*)["''][^>]*>([\s\S]*?)</a>')) {
        $href = $m.Groups[1].Value
        $anchor = ($m.Groups[2].Value -replace '<[^>]+>', ' ' -replace '\s+', ' ').Trim()
        if ($anchor -and $anchor.Length -gt 0 -and $anchor.Length -lt 80) {
            $links += "$anchor -> $href"
        }
    }

    # Queries mapped to this canonical
    $mappedQueries = @()
    foreach ($q in $queriesData) {
        if ($q.TargetUrl -eq $canonical) {
            $mappedQueries += [ordered]@{
                Query = $q.Query
                Impressions = $q.Impressions
                Clicks = $q.Clicks
                CTR = $q.CTR
                Position = $q.Position
                Confidence = $q.Confidence
            }
        }
    }

    # Language Counterpart (reference only)
    $isAr = $rel.StartsWith("ar/")
    $counterpartRel = if ($isAr) { $rel.Substring(3) } else { "ar/$rel" }
    $hasCounterpart = Test-Path $counterpartRel
    $counterpartTitle = ""
    $counterpartH1 = ""
    if ($hasCounterpart) {
        $cContent = [System.IO.File]::ReadAllText($counterpartRel, [System.Text.Encoding]::UTF8)
        if ($cContent -match '<title>([^<]+)</title>') { $counterpartTitle = $matches[1].Trim() }
        if ($cContent -match '<h1[^>]*>([\s\S]*?)</h1>') { $counterpartH1 = ($matches[1] -replace '<[^>]+>', ' ' -replace '\s+', ' ').Trim() }
    }

    $deepAudit += [ordered]@{
        RelPath = $rel
        Canonical = $canonical
        Clicks = $clicks
        Impressions = $impressions
        CTR = $ctr
        Position = $pos
        Title = $title
        TitleLength = $title.Length
        MetaDesc = $metaDesc
        MetaDescLength = $metaDesc.Length
        H1 = $h1
        H2Count = $h2s.Count
        H2s = $h2s
        H3Count = $h3s.Count
        H3s = ($h3s | Select-Object -First 10)
        InternalLinksCount = $links.Count
        SampleInternalLinks = ($links | Select-Object -First 8)
        MappedQueriesCount = $mappedQueries.Count
        MappedQueries = $mappedQueries
        Counterpart = [ordered]@{
            RelPath = $counterpartRel
            Exists = $hasCounterpart
            Title = $counterpartTitle
            H1 = $counterpartH1
        }
    }
}

$deepAudit | ConvertTo-Json -Depth 6 | Set-Content "scratch/9_high_priority_deep_audit.json" -Encoding UTF8
Write-Output "Successfully extracted deep audit data for all 9 High-Priority pages!"
