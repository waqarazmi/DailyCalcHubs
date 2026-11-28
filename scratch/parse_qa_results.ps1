$data = Get-Content 'C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\lang_toggle_init_qa_results.json' | ConvertFrom-Json
Write-Host "=== HEADER BUTTON RESULTS ==="
$rows = foreach ($item in $data) {
    [PSCustomObject]@{
        TestName  = $item.testName
        CLS       = $item.cls
        H_Visible = $item.headerBtn.isVisible
        H_Rect    = "$($item.headerBtn.rect.width)x$($item.headerBtn.rect.height) at ($($item.headerBtn.rect.x),$($item.headerBtn.rect.y))"
        H_Bg      = $item.headerBtn.bg
        H_Color   = $item.headerBtn.color
        H_Icon    = $item.headerBtn.iconColor
        TextDisp  = $item.headerBtn.textDisplay
    }
}
$rows | Format-Table -AutoSize

Write-Host "=== DRAWER BUTTON RESULTS ==="
$drawerRows = foreach ($item in $data) {
    if ($item.testName -like '*Drawer*') {
        [PSCustomObject]@{
            TestName  = $item.testName
            D_Visible = $item.drawerBtn.isVisible
            D_Rect    = "$($item.drawerBtn.rect.width)x$($item.drawerBtn.rect.height) at ($($item.drawerBtn.rect.x),$($item.drawerBtn.rect.y))"
            D_Bg      = $item.drawerBtn.bg
            D_Color   = $item.drawerBtn.color
            D_Text    = $item.drawerBtn.text
            D_Icon    = $item.drawerBtn.iconColor
        }
    }
}
$drawerRows | Format-Table -AutoSize
