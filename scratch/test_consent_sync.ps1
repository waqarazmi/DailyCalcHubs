$enc = [System.Text.UTF8Encoding]::new($false)
$ownerPath = "owner-mode.js"
$c = [System.IO.File]::ReadAllText($ownerPath, $enc)

# Let's inspect owner-mode.js around origPush
Write-Output "Found origPush: $($c.Contains('origPush'))"
