Get-ChildItem -Path . -Recurse | Where-Object { ($_.Extension -eq ".css" -or $_.Extension -eq ".html") -and $_.FullName -notmatch '\\(scratch|\.git)\\' } | ForEach-Object {
    $m = Select-String -Path $_.FullName -Pattern "calc-status-badge"
    if ($m) {
        foreach ($item in $m) {
            Write-Output ($item.Path + ":" + $item.LineNumber + " -> " + $item.Line.Trim())
        }
    }
}
