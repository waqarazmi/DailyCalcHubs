$root = (Get-Location).Path
$pages = Get-ChildItem -Path $root -Recurse -Filter *.html | Where-Object { $_.FullName -notmatch '\\DailyCalcHubs_Live\\scratch\\' }
Write-Host "Found $($pages.Count) html files"

$patterns = @{}

foreach ($page in $pages) {
    $content = [System.IO.File]::ReadAllText($page.FullName)
    $headerMatch = [regex]::Match($content, '(?s)<header.*?</header>')
    if ($headerMatch.Success) {
        $header = $headerMatch.Value
        
        $triggers = [regex]::Matches($header, '<(button|a)[^>]+aria-haspopup="true"[^>]*>')
        $tList = @()
        foreach ($t in $triggers) {
            $tList += ($t.Value -replace '\s+', ' ')
        }
        
        $hubLinks = [regex]::Matches($header, '<a[^>]+about-hub-link[^>]*>')
        foreach ($h in $hubLinks) {
            $tList += ($h.Value -replace '\s+', ' ')
        }
        
        $key = $tList -join " --- "
        if (-not $patterns.ContainsKey($key)) {
            $patterns[$key] = @()
        }
        $patterns[$key] += $page.FullName.Substring($root.Length)
    }
}

foreach ($k in $patterns.Keys) {
    Write-Host "================ PATTERN ($($patterns[$k].Count) pages) ================"
    Write-Host $k
    Write-Host "Sample pages:"
    $patterns[$k] | Select-Object -First 3 | ForEach-Object { Write-Host "  $_" }
}
