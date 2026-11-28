$data = Get-Content -Raw "scratch/speed_audit_cdp_results.json" | ConvertFrom-Json
foreach ($item in $data) {
    Write-Output "=========================================================="
    Write-Output "PAGE: $($item.Page) | VIEWPORT: $($item.Viewport) | MODE: $($item.Mode)"
    if ($item.Analysis.th) {
        $th = $item.Analysis.th
        Write-Output "  TH: Text='$($th.text)', Color='$($th.color)', Bg='$($th.backgroundColor)', Font='$($th.fontSize)'"
    }
    foreach ($r in $item.Analysis.rows) {
        $pName = $r.providerName
        $txt = $r.cellText
        $col = $r.computedColor
        $bg = $r.computedBg
        $ratio = $r.contrastAgainstBg
        $aa = $r.passesAa
        Write-Output "  -> $pName | Speed: '$txt' | Color: $col | Bg: $bg | Ratio: $ratio | Passes AA: $aa"
        if ($item.Viewport -eq "mobile") {
            Write-Output "     [Mobile] Label: $($r.mobileBeforeLabel) | LabelColor: $($r.mobileBeforeColor)"
        }
    }
}
