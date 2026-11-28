$zipPath = 'C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\.user_uploaded\media_1794239285557_8ca8d535.zip'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
foreach ($entry in $zip.Entries) {
    [Console]::WriteLine("{0,-35} : {1,8} bytes", $entry.FullName, $entry.Length)
}
$zip.Dispose()
