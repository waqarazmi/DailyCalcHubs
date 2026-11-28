$html = (Invoke-WebRequest -Uri 'https://dailycalchubs.com/saudi-iqama-calculator/' -UseBasicParsing).Content
if ($html -match 'setIqamaDuration') { Write-Host 'Found setIqamaDuration' }
if ($html -match 'pushState|replaceState') { Write-Host 'Found pushState/replaceState in live html' } else { Write-Host 'No pushState/replaceState in live html' }
