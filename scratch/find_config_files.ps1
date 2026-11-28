$tracked = git ls-files
foreach ($f in $tracked) {
    if ($f -match '\.(toml|ya?ml|json|config|_headers|_routes)$|^_|^[A-Z0-9_-]+$') {
        Write-Output $f
    }
}
