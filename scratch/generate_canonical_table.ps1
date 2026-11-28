[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$pages = Get-Content "scratch/page_complete_seo_audit.json" -Raw -Encoding UTF8 | ConvertFrom-Json

$sb = [System.Text.StringBuilder]::new()
$sb.AppendLine("| # | Canonical URL | Lang | Category Hub / Tool Type | Word Count | Int Links | Clicks | Imp | CTR | Position | GSC Status | Priority Framework |") | Out-Null
$sb.AppendLine("|---|---|:---:|---|---:|---:|---:|---:|:---:|---:|---|---|") | Out-Null

$idx = 1
foreach ($p in ($pages | Sort-Object { [int]$_.Impressions } -Descending)) {
    $shortUrl = $p.Canonical -replace 'https://dailycalchubs.com', ''
    if ($shortUrl -eq "") { 
        if ($p.RelPath -eq "404.html") { $shortUrl = "/404.html (Non-Canonical)" }
        else { $shortUrl = "/" }
    }

    $cat = "General / Institutional"
    if ($p.RelPath -match 'travel') { $cat = "Travel & Booking" }
    elseif ($p.RelPath -match 'salary') { $cat = "Saudi Salary & EOSB" }
    elseif ($p.RelPath -match 'iqama') { $cat = "Saudi Iqama & Labor" }
    elseif ($p.RelPath -match 'remittance') { $cat = "Saudi Remittance & FX" }
    elseif ($p.RelPath -match 'sip') { $cat = "Shariah SIP & Wealth" }
    elseif ($p.RelPath -match 'everyday') { $cat = "Everyday Tools" }
    elseif ($p.RelPath -match 'prayer') { $cat = "Prayer Times & Azan" }

    $sb.AppendLine("| $idx | `$shortUrl` | $($p.Lang) | $cat | $($p.WordCount) | $($p.InternalLinks) | $($p.Clicks) | $($p.Impressions) | $($p.CTR) | $([Math]::Round([double]$p.Position, 1)) | $($p.GscStatus) | $($p.Priority) |") | Out-Null
    $idx++
}

[System.IO.File]::WriteAllText("scratch/table_all_128_canonicals.md", $sb.ToString(), [System.Text.Encoding]::UTF8)
Write-Output "Saved canonical inventory table to scratch/table_all_128_canonicals.md"
