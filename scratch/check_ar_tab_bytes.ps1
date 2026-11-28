$raw = [System.IO.File]::ReadAllBytes('ar/about/index.html')
$text = [System.Text.Encoding]::UTF8.GetString($raw)
$idx = $text.IndexOf('mega-cat-tab-title">')
$idxTab = $text.IndexOf('mega-cat-tab-title">', $idx + 10) # Find the about one
$idxTabAbout = $text.IndexOf('id="tab-about"')
$idxSub = $text.IndexOf('mega-cat-tab-title">', $idxTabAbout)
$slice = $text.Substring($idxSub, 60)
for ($i = 0; $i -lt $slice.Length; $i++) {
    Write-Output ("Char: {0} ({1})" -f $slice[$i], [int][char]$slice[$i])
}
