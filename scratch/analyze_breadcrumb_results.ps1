$raw = Import-Clixml "scratch/breadcrumb_audit_raw.xml"

Write-Output "=== TOTAL OVERVIEW ==="
Write-Output "Total files: $($raw.Count)"
$nonHome = $raw | Where-Object { -not $_.IsRootHome }
Write-Output "Non-home canonical pages: $($nonHome.Count)"

$hasBc = $nonHome | Where-Object { $_.HasBreadcrumb }
$missingBc = $nonHome | Where-Object { -not $_.HasBreadcrumb }

Write-Output "Pages with breadcrumbs: $($hasBc.Count)"
Write-Output "Pages MISSING breadcrumbs: $($missingBc.Count)"

Write-Output "`n=== MISSING BREADCRUMB PAGES ==="
foreach ($m in $missingBc) {
    Write-Output "  [$($m.Lang.ToUpper())] [$($m.Category)] ($($m.PageType)) : $($m.RelPath)"
}

Write-Output "`n=== BREAKDOWN BY PAGE TYPE ==="
$nonHome | Group-Object PageType | ForEach-Object {
    $has = ($_.Group | Where-Object { $_.HasBreadcrumb }).Count
    $miss = ($_.Group | Where-Object { -not $_.HasBreadcrumb }).Count
    Write-Output "  $($_.Name) (Total: $($_.Count)) -> Present: $has, Missing: $miss"
}
