$filePath = Join-Path (Get-Location) 'saudi-salary-calculator/salary-increment/index.html'

# Read file with UTF8 encoding
$utf8WithBom = New-Object System.Text.UTF8Encoding($true)
$text = [System.IO.File]::ReadAllText($filePath, $utf8WithBom)

$oldMeta = '  <meta name="description" content="Calculate salary increment impact in Saudi Arabia. Compute new gross wage, net take-home pay, annual raise total, and compound growth on End of Service Gratuity.">'
$newMeta = '  <meta name="description" content="Simulate percentage or fixed-SAR salary increases in Saudi Arabia. Estimate new take-home pay, GOSI contributory wage, and five-year EOSB impact.">'

if ($text.Contains($oldMeta)) {
    $text = $text.Replace($oldMeta, $newMeta)
    [System.IO.File]::WriteAllText($filePath, $text, $utf8WithBom)
    Write-Output "Successfully replaced meta with BOM preserved."
} else {
    Write-Output "ERROR: oldMeta not found!"
}
