$zipPath = "C:\Users\HP\Downloads\https___dailycalchubs.com_-Performance-on-Search-2026-11-09.zip"
$destDir = "c:\Users\HP\.gemini\antigravity\scratch\DailyCalcHubs_Live\scratch\gsc_export_20261109"

if (Test-Path $destDir) {
    Remove-Item -Path $destDir -Recurse -Force
}
New-Item -ItemType Directory -Path $destDir -Force | Out-Null

Expand-Archive -Path $zipPath -DestinationPath $destDir -Force

Write-Output "Extracted contents:"
Get-ChildItem -Path $destDir | Select-Object Name, Length, LastWriteTime
