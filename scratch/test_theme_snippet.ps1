$text = [System.IO.File]::ReadAllText("theme.css")
$idx = $text.IndexOf("html[data-theme=""dark""] .provider-table td,")
if ($idx -ge 0) {
    Write-Output "Found at $idx"
    Write-Output "Snippet:"
    Write-Output ($text.Substring($idx, 150))
} else {
    Write-Output "Not found with double quotes, searching provider-table td"
    $idx2 = $text.IndexOf(".provider-table td,")
    Write-Output "Index: $idx2"
    Write-Output ($text.Substring($idx2 - 30, 150))
}
