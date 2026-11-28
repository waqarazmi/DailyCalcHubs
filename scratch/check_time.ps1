$d = [DateTime]::UtcNow
Write-Output "UTC: $($d.ToString('o'))"
Write-Output "DayOfWeek: $($d.DayOfWeek)"
$ast = $d.AddHours(3)
Write-Output "AST: $($ast.ToString('o'))"
Write-Output "AST Hour: $($ast.Hour)"
