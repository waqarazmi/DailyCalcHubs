$jsFiles = git ls-files '*.js'

foreach ($f in $jsFiles) {
    $txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $f), [System.Text.Encoding]::UTF8)
    $hasPushState = $txt -match 'pushState'
    $hasPopState = $txt -match 'popstate'
    $hasFetchPage = $txt -match 'fetch\('
    Write-Output ("FILE: {0,-25} | pushState: {1,-5} | popstate: {2,-5} | fetch: {3,-5}" -f $f, $hasPushState, $hasPopState, $hasFetchPage)
}
