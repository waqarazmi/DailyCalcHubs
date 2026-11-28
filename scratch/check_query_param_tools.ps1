$data = Get-Content .\navigation-data.json | ConvertFrom-Json
$results = @()
foreach ($cat in $data.categories) {
    foreach ($tool in $cat.enTools) {
        if ($tool.url -match '\?') {
            $results += [PSCustomObject]@{
                Category = $cat.key
                Lang = 'en'
                Title = $tool.title
                Url = $tool.url
            }
        }
    }
    foreach ($tool in $cat.arTools) {
        if ($tool.url -match '\?') {
            $results += [PSCustomObject]@{
                Category = $cat.key
                Lang = 'ar'
                Title = $tool.title
                Url = $tool.url
            }
        }
    }
}
$results | Format-Table -AutoSize
Write-Host "Total query param tools found: $($results.Count)"
