$root = (Get-Location).Path
$pages = Get-ChildItem -Path $root -Recurse -Filter *.html | Where-Object { $_.FullName -notmatch '\\DailyCalcHubs_Live\\scratch\\' }

$allHeaderInteractive = @{}

foreach ($page in $pages) {
    $content = [System.IO.File]::ReadAllText($page.FullName)
    $headerMatch = [regex]::Match($content, '(?s)<header.*?</header>')
    if ($headerMatch.Success) {
        $header = $headerMatch.Value
        
        # Matches any button, anchor, select, input in header
        $elements = [regex]::Matches($header, '<(button|a|select|input)[^>]*>')
        foreach ($el in $elements) {
            $tag = $el.Value -replace '\s+', ' '
            # Extract tag name, class, id
            $nameMatch = [regex]::Match($tag, '<(\w+)')
            $classMatch = [regex]::Match($tag, 'class="([^"]+)"')
            $idMatch = [regex]::Match($tag, 'id="([^"]+)"')
            
            $key = "$($nameMatch.Groups[1].Value) | class: $($classMatch.Groups[1].Value) | id: $($idMatch.Groups[1].Value)"
            if (-not $allHeaderInteractive.ContainsKey($key)) {
                $allHeaderInteractive[$key] = 0
            }
            $allHeaderInteractive[$key]++
        }
    }
}

foreach ($k in ($allHeaderInteractive.Keys | Sort-Object)) {
    Write-Host "$($allHeaderInteractive[$k]) times: $k"
}
