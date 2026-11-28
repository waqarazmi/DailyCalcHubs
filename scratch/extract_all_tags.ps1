$files = @(
    'travel-booking-calculator/index.html',
    'travel-booking-calculator/expense-split/index.html',
    'saudi-salary-calculator/index.html',
    'saudi-salary-calculator/eosb/index.html',
    'saudi-remittance-calculator/sar-to-inr/index.html',
    'everyday-smart-calculator/fuel-cost-calculator/index.html',
    'saudi-salary-calculator/salary-increment/index.html',
    'saudi-remittance-calculator/remittance-fee/index.html',
    'ar/terms/index.html'
)

foreach ($f in $files) {
    $content = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $f), [System.Text.Encoding]::UTF8)
    $title = ''
    $meta = ''
    $h1 = ''
    if ($content -match '<title>(.*?)</title>') { $title = $matches[1] }
    if ($content -match '<meta\s+name=["'']description["'']\s+content=["''](.*?)["'']') { $meta = $matches[1] }
    if ($content -match '<h1[^>]*>(.*?)</h1>') { $h1 = $matches[1] }
    
    [Console]::WriteLine("FILE: {0}", $f)
    [Console]::WriteLine("  TITLE ({0} chars): {1}", $title.Length, $title)
    [Console]::WriteLine("  META  ({0} chars): {1}", $meta.Length, $meta)
    [Console]::WriteLine("  H1    ({0} chars): {1}", $h1.Length, $h1)
    [Console]::WriteLine("-----------------------------------------")
}
