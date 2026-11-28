$jsonText = Get-Content -Raw -Encoding utf8 "scratch/speed_detailed_audit.json"
$data = ConvertFrom-Json $jsonText

foreach ($item in $data) {
    Write-Host "==========================================================" -ForegroundColor Cyan
    Write-Host "PAGE: $($item.Page) | MODE: $($item.Mode)" -ForegroundColor Yellow
    if ($item.Data.th) {
        Write-Host "  HEADER: text='$($item.Data.th.text)', color='$($item.Data.th.color)', bg='$($item.Data.th.bg)', font='$($item.Data.th.fontSize)'"
    }
    foreach ($p in $item.Data.providers) {
        $name = $p.name
        $txt = $p.speedText
        $col = $p.color
        $bg = $p.effectiveBg
        $ratio = $p.contrastRatio
        $aa = $p.passesAA
        $span = $p.hasSpan
        $fs = $p.fontSize
        $line = "  * $name | Text: '$txt' | Color: $col | Bg: $bg | Font: $fs | Span: $span | Contrast: ${ratio}:1 | AA: $aa"
        if ($aa) {
            Write-Host $line -ForegroundColor Green
        } else {
            Write-Host $line -ForegroundColor Red
        }
    }
}
