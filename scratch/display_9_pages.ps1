$data = Get-Content "scratch/9_high_priority_deep_audit.json" -Raw -Encoding UTF8 | ConvertFrom-Json

foreach ($p in $data) {
    Write-Output "================================================================================"
    Write-Output "PAGE: $($p.Canonical) ($($p.RelPath))"
    Write-Output "GSC: Impressions=$($p.Impressions) | Clicks=$($p.Clicks) | CTR=$($p.CTR) | Pos=$($p.Position)"
    Write-Output "TITLE ($($p.TitleLength) ch): $($p.Title)"
    Write-Output "META DESC ($($p.MetaDescLength) ch): $($p.MetaDesc)"
    Write-Output "H1: $($p.H1)"
    Write-Output "H2s ($($p.H2Count)): $(($p.H2s) -join ' | ')"
    Write-Output "Mapped Queries ($($p.MappedQueriesCount)):"
    foreach ($q in $p.MappedQueries) {
        Write-Output "   - '$($q.Query)' [Imp: $($q.Impressions), Clicks: $($q.Clicks), Pos: $($q.Position), Conf: $($q.Confidence)]"
    }
    Write-Output "Counterpart: $($p.Counterpart.RelPath) -> $($p.Counterpart.Title)"
    Write-Output ""
}
