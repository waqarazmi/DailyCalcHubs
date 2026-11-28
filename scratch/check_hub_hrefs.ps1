$hub = [System.IO.File]::ReadAllText((Join-Path (Get-Location) 'travel-booking-calculator/index.html'), [System.Text.Encoding]::UTF8)
$links = [regex]::Matches($hub, '<a\s+[^>]*href=["'']([^"'']+)["''][^>]*>(.*?)</a>')
foreach ($m in $links) {
    [Console]::WriteLine("HREF: {0,-50} | TEXT: {1}", $m.Groups[1].Value, $m.Groups[2].Value.Trim())
}
