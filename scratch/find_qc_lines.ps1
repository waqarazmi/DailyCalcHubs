$content = Get-Content "scratch/report_sections_1_to_17.md" -Raw -Encoding UTF8

Write-Output "Searching for EOSB competition references:"
$matchesEosb = [regex]::Matches($content, '(?m)^.*(?:Qiwa|ceiling|competition).*$')
foreach ($m in $matchesEosb) { Write-Output "  $($m.Value)" }

Write-Output "`nSearching for cannibalization conclusion references:"
$matchesCann = [regex]::Matches($content, '(?m)^.*(?:cannibalization|Cannibalization).*$')
foreach ($m in $matchesCann) { Write-Output "  $($m.Value)" }

Write-Output "`nSearching for 88 and 56 count references:"
$matchesCounts = [regex]::Matches($content, '(?m)^.*(?:88|56 pages).*$')
foreach ($m in $matchesCounts) { Write-Output "  $($m.Value)" }
