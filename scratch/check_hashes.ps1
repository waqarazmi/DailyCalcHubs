$f1 = 'C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\.user_uploaded\media_1794239285557_8ca8d535.zip'
$f2 = 'C:\Users\HP\Downloads\https___dailycalchubs.com_-Performance-on-Search-2026-11-09.zip'
Write-Output ("Uploaded hash: " + (Get-FileHash $f1).Hash)
Write-Output ("Download hash: " + (Get-FileHash $f2).Hash)
