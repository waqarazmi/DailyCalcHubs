$lines = [System.IO.File]::ReadAllLines('mobile-nav.js')
$idx = $lines[9].IndexOf('"key":"about"')
if ($idx -ge 0) {
    Write-Output $lines[9].Substring($idx)
} else {
    Write-Output "not found"
}
