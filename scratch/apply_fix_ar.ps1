$filePath = (Resolve-Path "ar/contact/index.html").Path
$lines = [System.IO.File]::ReadAllLines($filePath, [System.Text.Encoding]::UTF8)

# Verify boundaries
if ($lines[1525] -notmatch "statusBox\.className = 'form-status success';" -or
    $lines[1536] -notmatch "renderLocalTicketHistory\(\);") {
    Write-Error "Line boundary mismatch! Aborting."
    exit 1
}

# Construct the replacement lines
$newBlock = [System.Collections.Generic.List[string]]::new()
$newBlock.Add("        statusBox.className = 'form-status success';")
$newBlock.Add("        let fallbackResponse = ``")
for ($i = 1527; $i -le 1532; $i++) {
    $newBlock.Add($lines[$i])
}
$newBlock.Add("        `;")
$newBlock.Add("")

# Copy triage lines (1467 to 1491) with htmlResponse replaced by fallbackResponse
for ($i = 1467; $i -le 1491; $i++) {
    $line = $lines[$i]
    $line = $line.Replace("htmlResponse +=", "fallbackResponse +=")
    $newBlock.Add($line)
}

$newBlock.Add("")
$newBlock.Add("        statusBox.innerHTML = fallbackResponse;")
$newBlock.Add("        statusBox.style.display = 'block';")
$newBlock.Add("        document.getElementById('contactForm').reset();")
$newBlock.Add("        renderLocalTicketHistory();")
$newBlock.Add("")

# Copy scroll block (1499 to 1511)
for ($i = 1499; $i -le 1511; $i++) {
    $newBlock.Add($lines[$i])
}

$finalLines = [System.Collections.Generic.List[string]]::new()
# Add before 1525
for ($i = 0; $i -lt 1525; $i++) {
    $finalLines.Add($lines[$i])
}
# Add newBlock
foreach ($line in $newBlock) {
    $finalLines.Add($line)
}
# Add after 1536 (from 1537 onwards)
for ($i = 1537; $i -lt $lines.Length; $i++) {
    $finalLines.Add($lines[$i])
}

# Write out with UTF-8 without BOM (matching original file encoding)
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllLines($filePath, $finalLines.ToArray(), $utf8NoBom)
Write-Host "Updated ar/contact/index.html successfully."
