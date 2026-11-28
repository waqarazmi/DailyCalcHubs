$pages = Get-ChildItem -Path "saudi-remittance-calculator", "ar/saudi-remittance-calculator" -Recurse -Filter "index.html"
$results = foreach ($p in $pages) {
    $rel = $p.FullName.Substring((Get-Location).Path.Length + 1)
    $content = Get-Content $p.FullName -Raw
    $hasJs = $content -match "remittance-providers\.js"
    $hasContainer = $content -match 'id="providerComparisonTable"'
    $hasOtherTable = $content -match 'class="provider-table"'
    $hasRenderCall = $content -match 'renderComparisonTable'
    $hasSpeedWord = $content -match 'Speed|سرعة الإيداع|provider-cell-speed'
    
    [PSCustomObject]@{
        Page = $rel
        HasScript = $hasJs
        HasContainer = $hasContainer
        HasRenderCall = $hasRenderCall
        HasOtherTable = $hasOtherTable
        HasSpeedInHtml = $hasSpeedWord
    }
}
$results | Format-Table -AutoSize
