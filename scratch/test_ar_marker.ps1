$arPath = "ar/about/index.html"
$content = [System.IO.File]::ReadAllText($arPath, [System.Text.Encoding]::UTF8)

$marker = '<div class="pillar-icon"><i class="fas fa-eye"></i></div>'
$idx = $content.IndexOf($marker)

$marker2 = "</div>`r`n      </div>"
$divEnd = $content.IndexOf($marker2, $idx)
if ($divEnd -lt 0) {
    $marker2 = "</div>`n      </div>"
    $divEnd = $content.IndexOf($marker2, $idx)
}

$insertPos = $divEnd + $marker2.Length
Write-Output ("Following text: [" + $content.Substring($insertPos, 60) + "]")
