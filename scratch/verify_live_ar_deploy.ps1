$cb = Get-Random
$res = curl.exe -s "https://dailycalchubs.com/ar/saudi-iqama-calculator/?cb=$cb"
if ($res -match "syncIqamaLangToggleHref") {
    Write-Host "Arabic live page verified with commit 572b543!"
} else {
    Write-Host "Arabic live page not yet updated"
}
