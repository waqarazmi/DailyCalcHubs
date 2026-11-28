[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$html = [System.IO.File]::ReadAllText("travel-booking-calculator/expense-split/index.html", [System.Text.Encoding]::UTF8)

Write-Output "=== EXPENSE SPLIT FUNCTIONALITY INSPECTION ==="
if ($html -match 'id=["'']calculatorForm["''][\s\S]*?</form>') {
    Write-Output "Form Found:"
    $form = $matches[0]
    [regex]::Matches($form, '<label[^>]*>([\s\S]*?)</label>') | ForEach-Object {
        Write-Output "  Label: $(($_.Groups[1].Value -replace '<[^>]+>', ' ').Trim())"
    }
}

# Check for settlement matrix or unequal splits
Write-Output "Settlement / Split Logic in Script:"
if ($html -match 'function\s+calculateSplit[\s\S]*?\{') {
    Write-Output "calculateSplit function exists"
}
if ($html -match 'who owes whom|settlement|unequal|splitMethod') {
    Write-Output "Settlement / split mentions found in code"
}
