$filePath = "navigation-data.json"
$bytes = [System.IO.File]::ReadAllBytes($filePath)
$text = [System.Text.Encoding]::UTF8.GetString($bytes).TrimStart([char]0xFEFF)

$oldTitle = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u062a\u0635\u0644\u0020\u0628\u0646\u0627")
$newTitle = [System.Text.RegularExpressions.Regex]::Unescape("\u0627\u0644\u062a\u0648\u0627\u0635\u0644\u0020\u0648\u0627\u0644\u062f\u0639\u0645")

$target = '"title":  "' + $oldTitle + '"'
$replacement = '"title":  "' + $newTitle + '"'

if ($text.Contains($target)) {
    $newText = $text.Replace($target, $replacement)
    $utf8WithBom = New-Object System.Text.UTF8Encoding($true)
    [System.IO.File]::WriteAllText($filePath, $newText, $utf8WithBom)
    Write-Output "Successfully updated navigation-data.json cleanly"
} else {
    Write-Error "Target string not found in navigation-data.json"
}
