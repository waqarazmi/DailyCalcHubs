$zipPath = 'C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\.user_uploaded\media_1794239285557_8ca8d535.zip'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [System.IO.Compression.ZipFile]::OpenRead($zipPath)

foreach ($entry in $zip.Entries) {
    if ($entry.Name -eq 'Queries.csv') {
        $stream = $entry.Open()
        $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::UTF8)
        $header = $reader.ReadLine()
        [Console]::WriteLine("Header: {0}", $header)
        
        $queries = @()
        while (-not $reader.EndOfStream) {
            $line = $reader.ReadLine()
            if ($line -match 'travel|booking|expense|split|salary|eosb|inr|fuel|increment|remittance|terms|شروط') {
                $queries += $line
            }
        }
        [Console]::WriteLine("Found {0} matching queries", $queries.Count)
        $queries | Select-Object -First 20 | ForEach-Object { [Console]::WriteLine($_) }
        $reader.Close()
        $stream.Close()
    }
}
$zip.Dispose()
