$respContact = Invoke-WebRequest -Uri "https://dailycalchubs.com/contact/?t=debug" -UseBasicParsing
Write-Output "=== CONTACT CONTENT SNIPPET ==="
if ($respContact.Content -match 'breadcrumbs') {
    Write-Output "Matched breadcrumbs in contact!"
    # Print lines with breadcrumb
    $lines = $respContact.Content -split "`n"
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match 'breadcrumb') {
            Write-Output ("Line " + $i + ": " + $lines[$i])
            if ($i + 1 -lt $lines.Count) { Write-Output ("Line " + ($i+1) + ": " + $lines[$i+1]) }
            if ($i + 2 -lt $lines.Count) { Write-Output ("Line " + ($i+2) + ": " + $lines[$i+2]) }
        }
    }
} else {
    Write-Output "No breadcrumbs found in contact!"
}

$respTravel = Invoke-WebRequest -Uri "https://dailycalchubs.com/travel-booking-calculator/?t=debug" -UseBasicParsing
Write-Output "=== TRAVEL CONTENT SNIPPET ==="
if ($respTravel.Content -match 'breadcrumbs') {
    Write-Output "Matched breadcrumbs in travel!"
    $lines = $respTravel.Content -split "`n"
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match 'breadcrumb') {
            Write-Output ("Line " + $i + ": " + $lines[$i])
            if ($i + 1 -lt $lines.Count) { Write-Output ("Line " + ($i+1) + ": " + $lines[$i+1]) }
            if ($i + 2 -lt $lines.Count) { Write-Output ("Line " + ($i+2) + ": " + $lines[$i+2]) }
        }
    }
} else {
    Write-Output "No breadcrumbs found in travel!"
}
