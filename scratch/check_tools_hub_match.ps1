$d = Get-Content navigation-data.json -Raw -Encoding UTF8 | ConvertFrom-Json
foreach ($c in $d.categories) {
    foreach ($t in $c.enTools) {
        if ($t.url -eq $c.enHub) {
            Write-Output "EN Match: $($c.key) -> $($t.url) ($($t.title))"
        }
    }
    foreach ($t in $c.arTools) {
        if ($t.url -eq $c.arHub) {
            Write-Output "AR Match: $($c.key) -> $($t.url) ($($t.title))"
        }
    }
}
