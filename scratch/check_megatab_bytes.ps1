$raw = [System.IO.File]::ReadAllBytes('about/index.html')
$text = [System.Text.Encoding]::UTF8.GetString($raw)
$idx = $text.IndexOf('mega-cat-tab-title">Company')
if ($idx -ge 0) {
    $slice = $text.Substring($idx, 60)
    for ($i = 0; $i -lt $slice.Length; $i++) {
        $c = [int][char]$slice[$i]
        Write-Output ("Char: {0} ({1})" -f $slice[$i], $c)
    }
}
