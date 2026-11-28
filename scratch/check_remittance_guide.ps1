$file = 'saudi-remittance-calculator/remittance-fee/index.html'
$txt = [System.IO.File]::ReadAllText((Join-Path (Get-Location) $file), [System.Text.Encoding]::UTF8)

# Find content after calculator
$idx = $txt.IndexOf('class="faq-section"')
if ($idx -lt 0) { $idx = $txt.IndexOf('class="guide-section"') }
if ($idx -lt 0) { $idx = $txt.IndexOf('class="content-section"') }
if ($idx -lt 0) { $idx = $txt.IndexOf('id="articleContent"') }
if ($idx -lt 0) { $idx = $txt.IndexOf('class="seo-content"') }

Write-Output ("Index found: $idx")
if ($idx -ge 0) {
    $sub = $txt.Substring($idx, [Math]::Min(3000, $txt.Length - $idx))
    $clean = [regex]::Replace($sub, '<[^>]+>', ' ')
    $clean = [regex]::Replace($clean, '\s+', ' ')
    Write-Output ($clean.Substring(0, [Math]::Min(2000, $clean.Length)))
}
