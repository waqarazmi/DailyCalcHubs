$d = Get-Content navigation-data.json -Raw -Encoding UTF8 | ConvertFrom-Json
foreach ($c in $d.categories) {
    foreach ($t in $c.enTools) {
        if ($t.url -match '\?') {
            Write-Output "EN Tool with Query: $($c.key) -> $($t.url) ($($t.title))"
        }
    }
    foreach ($t in $c.arTools) {
        if ($t.url -match '\?') {
            Write-Output "AR Tool with Query: $($c.key) -> $($t.url) ($($t.title))"
        }
    }
}
