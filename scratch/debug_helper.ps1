# Modify SafeReplace to show which label failed
$ErrorActionPreference = "Stop"

function SafeReplace($text, $find, $repl, $label) {
    $normText = $text.Replace("`r`n", "`n")
    $normFind = $find.Replace("`r`n", "`n")
    $normRepl = $repl.Replace("`r`n", "`n")
    if (-not $normText.Contains($normFind)) {
        throw "Could not find target block for [$label]!"
    }
    return $normText.Replace($normFind, $normRepl)
}
