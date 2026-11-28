$root = (Get-Location).Path
$allHtml = Get-ChildItem -Path $root -Recurse -Filter "*.html" | Where-Object { $_.FullName -notmatch "scratch" }

$calcKeywords = @(
    "saudi-remittance-calculator",
    "saudi-salary-calculator",
    "saudi-iqama-calculator",
    "prayer-times",
    "everyday-smart-calculator",
    "shariah-sip-calculator",
    "travel-booking-calculator",
    "guides"
)

$infoPages = @()

foreach ($file in $allHtml) {
    $rel = $file.FullName.Substring($root.Length).TrimStart('\', '/')
    $isCalc = $false
    foreach ($kw in $calcKeywords) {
        if ($rel -like "*$kw*") {
            $isCalc = $true
            break
        }
    }
    if (-not $isCalc) {
        $infoPages += $rel
    }
}

Write-Output "Non-calculator pages:"
$infoPages | ForEach-Object { Write-Output " - $_" }
