$encNoBom = [System.Text.UTF8Encoding]::new($false)
$encWithBom = [System.Text.UTF8Encoding]::new($true)

$c1 = [System.IO.File]::ReadAllText("index.html", $encNoBom)
$c1 = $c1 -replace "\r\n", "`n"
[System.IO.File]::WriteAllText("index.html", $c1, $encNoBom)

$c2 = [System.IO.File]::ReadAllText("ar/index.html", $encWithBom)
$c2 = $c2 -replace "\r\n", "`n"
[System.IO.File]::WriteAllText("ar/index.html", $c2, $encWithBom)
