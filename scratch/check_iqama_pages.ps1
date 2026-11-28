$ErrorActionPreference = "Stop"

$inv = Import-Csv -Path "$PSScriptRoot\page_inventory_raw.csv" -Encoding UTF8
$iqamaPages = $inv | Where-Object { $_.PageUrl -like "*saudi-iqama-calculator*" }

Write-Output "Total Iqama Pages: $($iqamaPages.Count)"
foreach ($p in $iqamaPages) {
    Write-Output "[$($p.HtmlLang)] $($p.PageUrl) -> $($p.DesktopBtnHref)"
}
