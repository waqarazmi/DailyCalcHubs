$en = [System.IO.File]::ReadAllText("contact/index.html")
$ar = [System.IO.File]::ReadAllText("ar/contact/index.html")

Write-Output "=== English submit logic check ==="
Write-Output "Has try block: $($en.Contains('try {'))"
Write-Output "Has catch block: $($en.Contains('} catch (err) {'))"
Write-Output "Has scroll in try: $($en.Contains('// Smooth scroll to confirmation card accounting for sticky header'))"
Write-Output "Has fallback text: $($en.Contains('Your inquiry has been registered.'))"

Write-Output "`n=== Arabic submit logic check ==="
Write-Output "Has try block: $($ar.Contains('try {'))"
Write-Output "Has catch block: $($ar.Contains('} catch (err) {'))"
Write-Output "Has scroll in try: $($ar.Contains('// Smooth scroll to confirmation card accounting for sticky header'))"
Write-Output "Has fallback text: $($ar.Contains('تم تسجيل استفسارك بنجاح.'))"
