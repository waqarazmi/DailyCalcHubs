$searchPaths = @(
    "C:\Users\HP\Downloads",
    "c:\Users\HP\.gemini\antigravity\scratch\DailyCalcHubs_Live",
    "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52",
    "C:\Users\HP\Desktop",
    "C:\Users\HP"
)

$targetName = "https___dailycalchubs.com_-Performance-on-Search-2026-11-09.zip"

Write-Output "Searching for $targetName..."

foreach ($p in $searchPaths) {
    if (Test-Path $p) {
        Write-Output "Checking $p..."
        $exact = Join-Path $p $targetName
        if (Test-Path $exact) {
            Write-Output "FOUND EXACT: $exact"
        }
        Get-ChildItem -Path $p -Filter "*Performance-on-Search*.zip" -ErrorAction SilentlyContinue | ForEach-Object {
            Write-Output "FOUND MATCH: $($_.FullName)"
        }
    }
}
