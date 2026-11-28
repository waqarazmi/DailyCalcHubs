$file = 'saudi-salary-calculator/salary-increment/index.html'
$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $file), [System.Text.Encoding]::UTF8)

# Find the form and results section
$resultsMatch = [regex]::Match($txt, '(?s)<div[^>]*class=["''][^"'']*result[^"'']*["''][^>]*>.*?</div>\s*</div>')
if ($resultsMatch.Success) {
    Write-Output ($resultsMatch.Value.Substring(0, [Math]::Min(1500, $resultsMatch.Value.Length)))
} else {
    # search for card-result or output cards
    $cards = [regex]::Matches($txt, '(?s)<div[^>]*class=["''][^"'']*(?:output|result|card-stat)[^"'']*["''][^>]*>.*?</div>')
    foreach ($c in $cards) {
        Write-Output ("CARD: " + $c.Value.Substring(0, [Math]::Min(200, $c.Value.Length)))
    }
}
